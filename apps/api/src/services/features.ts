// Features on for chosen people. A feature is off until the developer turns it
// on for everyone, a group, a person or a number of lifters in 100, and off
// again the moment they take that back: no app update either way.
import { createHash } from "node:crypto";
import { eq, sql } from "drizzle-orm";
import type { z } from "zod";
import { FEATURES, FeatureName } from "@topset/schema/features.ts";
import type { FeatureList } from "@topset/schema/features.ts";
import { NamedPersonID } from "@topset/schema/ids.ts";
import type { AthleteID } from "@topset/schema/ids.ts";
import type {
  FeatureState,
  ListFeaturesOutput,
  SetFeatureInput,
  SetFeatureOutput,
} from "@topset/schema/mcp/developerPeople.ts";
import { EVERYONE, groupTarget, personTarget } from "@topset/schema/people.ts";
import { featureTargets, namedPeople } from "../db/people.ts";
import type { Caller, Deps } from "./caller.ts";
import { notDeveloper } from "./developerPeople.ts";
import { peopleText } from "./display.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { targetsOf } from "./people.ts";
import { writeMeta } from "./rows.ts";

const PERCENT = "percent";

type Row = typeof featureTargets.$inferSelect;
type SetInput = z.output<typeof SetFeatureInput>;

/** Where a lifter falls among 100, for one feature: always the same, and different for each feature. */
export function placeIn100(feature: string, lifter: AthleteID): number {
  return createHash("sha256").update(`${feature}:${lifter}`).digest().readUInt32BE(0) % 100;
}

/** The features on for the caller, in a fixed order. */
export async function featuresOf(deps: Deps, caller: Caller): Promise<FeatureName[]> {
  const [targets, rows] = await Promise.all([targetsOf(deps, caller), deps.db.select().from(featureTargets)]);
  const isOn = (row: Row): boolean =>
    row.target === PERCENT
      ? placeIn100(row.feature, caller.athleteId) < (row.percent ?? 0)
      : targets.includes(row.target);
  const on = new Set(rows.filter(isOn).map((row) => row.feature));
  return FeatureName.options.filter((name) => on.has(name));
}

/**
 * The oldest app build that still works well with this server. Raise it when a change leaves an older app
 * short of something its lifter needs: every app below it says there is an update, and goes on working.
 */
export const OLDEST_BUILD = 0;

/** What the lifter's app reads once a minute. */
export async function featureList(deps: Deps, caller: Caller): Promise<FeatureList> {
  return { features: await featuresOf(deps, caller), oldest_build: OLDEST_BUILD };
}

/** What an app with no account reads: what is on for everyone, and nothing about anyone. */
export async function featuresForEveryone(deps: Deps): Promise<FeatureList> {
  const rows = await deps.db.select().from(featureTargets).where(eq(featureTargets.target, EVERYONE));
  const on = new Set(rows.map((row) => row.feature));
  return { features: FeatureName.options.filter((name) => on.has(name)), oldest_build: OLDEST_BUILD };
}

const afterPrefix = (rows: readonly Row[], prefix: string): string[] =>
  rows.filter((row) => row.target.startsWith(prefix)).map((row) => row.target.slice(prefix.length));

function stateOf(feature: FeatureName, all: readonly Row[]): FeatureState {
  const rows = all.filter((row) => row.feature === feature);
  return {
    feature,
    what: FEATURES[feature],
    everyone: rows.some((row) => row.target === EVERYONE),
    percent: rows.find((row) => row.target === PERCENT)?.percent ?? 0,
    groups: afterPrefix(rows, "group:").toSorted(),
    people: afterPrefix(rows, "person:")
      .toSorted()
      .map((id) => NamedPersonID.parse(id)),
  };
}

/** "everyone", "off", or "family and 2 people". */
function audienceOf(state: FeatureState) {
  if (state.everyone) {
    return "on for everyone";
  }
  const parts = [
    ...state.groups,
    ...(state.people.length === 0 ? [] : [peopleText(state.people.length)]),
    ...(state.percent === 0 ? [] : [`${state.percent} lifters in 100`]),
  ];
  return parts.length === 0 ? "off" : `on for ${parts.join(", ")}`;
}

export async function listFeatures(deps: Deps, caller: Caller): Promise<z.input<typeof ListFeaturesOutput> | Failure> {
  const refused = notDeveloper(caller);
  if (refused !== null) {
    return refused;
  }
  const rows = await deps.db.select().from(featureTargets);
  const features = FeatureName.options.map((name) => stateOf(name, rows));
  return { headline: features.map((state) => `${state.feature}: ${audienceOf(state)}`).join("; "), features };
}

/**
 * Refuses anyone but the developer. A group nobody is in, or a person nobody named, is a slip and refused
 * too, so nothing is ever given to no one unseen.
 */
export async function refusedAudience(
  deps: Deps,
  caller: Caller,
  input: Pick<SetInput, "groups" | "people">,
): Promise<Failure | null> {
  const refused = notDeveloper(caller);
  if (refused !== null) {
    return refused;
  }
  const named = await deps.db.select({ id: namedPeople.id, groups: namedPeople.groups }).from(namedPeople);
  const groups = new Set(named.flatMap((row) => row.groups));
  const ids = new Set(named.map((row) => row.id));
  if (input.groups.every((group) => groups.has(group)) && input.people.every((id) => ids.has(id))) {
    return null;
  }
  return failure("not_found", {
    message: "Nobody is in one of those groups, or one of those people hasn't been named.",
    fix: "Call list_people for the groups and ids, or name people with save_people first.",
  });
}

/** Sets who has a feature, replacing who had it. */
export async function setFeature(
  deps: Deps,
  caller: Caller,
  input: SetInput,
): Promise<z.input<typeof SetFeatureOutput> | Failure> {
  const refused = await refusedAudience(deps, caller, input);
  if (refused !== null) {
    return refused;
  }
  const targets = new Set([
    ...(input.everyone ? [EVERYONE] : []),
    ...input.groups.map(groupTarget),
    ...input.people.map(personTarget),
    ...(input.percent > 0 ? [PERCENT] : []),
  ]);
  const now = deps.now();
  const { feature: name, percent } = input;
  const rows = [...targets].map((target) =>
    Object.assign(writeMeta(caller, now), { feature: name, target, percent: target === PERCENT ? percent : null }),
  );
  await deps.db.transaction(async (tx) => {
    // Two calls at once take turns, so the second replaces the first whole.
    await tx.execute(sql`select pg_advisory_xact_lock(hashtext(${`feature:${input.feature}`}))`);
    await tx.delete(featureTargets).where(eq(featureTargets.feature, input.feature));
    if (rows.length > 0) {
      await tx.insert(featureTargets).values(rows);
    }
  });
  const stored = await deps.db.select().from(featureTargets).where(eq(featureTargets.feature, input.feature));
  const feature = stateOf(input.feature, stored);
  return { headline: `${input.feature} is ${audienceOf(feature)}.`, feature };
}
