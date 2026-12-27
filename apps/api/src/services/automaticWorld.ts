// Everyone in the caller's automatic challenges with the training they are
// scored on, in a fixed number of queries. Only friends who have one of the
// caller's on are loaded, and nobody's training is read while the caller has none.
import { inArray } from "drizzle-orm";
import type { AutomaticKind } from "@topset/schema/automaticChallenges.ts";
import type { AthleteID } from "@topset/schema/ids.ts";
import { addDays } from "@topset/training/weeks.ts";
import { athletes } from "../db/athletes.ts";
import { automaticChallenges } from "../db/automaticChallenges.ts";
import type { Span } from "./automaticPeriods.ts";
import type { Entry } from "./automaticScores.ts";
import type { Caller, Deps } from "./caller.ts";
import { loadLifters } from "./friendLoad.ts";
import { runsBetween } from "./friendMileRuns.ts";
import { programsSince } from "./friendWeeks.ts";
import { friendIdsOf } from "./friendships.ts";
import { localDate } from "./periods.ts";

export type SwitchRow = typeof automaticChallenges.$inferSelect;

/** How far back a finished month is still worked out for someone who hasn't opened Topset since. */
export const BACK_DAYS = 100;

export interface AutomaticWorld {
  /** The caller's day. */
  readonly today: string;
  /** The caller's switches and their friends', the first turned on first. */
  readonly switches: readonly SwitchRow[];
  /** Everyone in one of the caller's; empty while none is on. */
  readonly entries: ReadonlyMap<AthleteID, Entry>;
  readonly zones: ReadonlyMap<AthleteID, string>;
}

export const isOn = (row: SwitchRow): boolean => row.startsOn !== null && row.offOn === null;

/** Whether the whole of a week or month counts for someone: on by its first day, and not turned off in it. */
export const countsIn = (row: SwitchRow, period: Span): boolean =>
  row.startsOn !== null && row.startsOn <= period.from && (row.offOn === null || row.offOn > period.to);

/** The time zones of the caller and the given friends; none without a profile. */
export async function zonesOf(
  deps: Deps,
  caller: Caller,
  friendIds: readonly AthleteID[],
): Promise<Map<AthleteID, string>> {
  const rows = await deps.db
    .select({ id: athletes.id, tz: athletes.tz })
    .from(athletes)
    .where(inArray(athletes.id, [caller.athleteId, ...friendIds]));
  return new Map(rows.map((row) => [row.id, row.tz]));
}

/** The training of everyone who shares one of the caller's kinds. */
async function entriesOf(
  deps: Deps,
  caller: Caller,
  scope: { switches: readonly SwitchRow[]; kinds: ReadonlySet<AutomaticKind>; today: string },
): Promise<Map<AthleteID, Entry>> {
  const { switches, kinds, today } = scope;
  if (kinds.size === 0) {
    return new Map();
  }
  const shared = switches.filter((row) => row.athleteId !== caller.athleteId && kinds.has(row.kind));
  const friendIds = [...new Set(shared.map((row) => row.athleteId))];
  const from = addDays(today, -BACK_DAYS);
  const [lifters, ran, runs] = await Promise.all([
    loadLifters(deps, caller, { friendIds }),
    kinds.has("plan") ? programsSince(deps, caller, { friendIds, from }) : null,
    kinds.has("fastest_mile")
      ? runsBetween(deps, caller, { others: friendIds, days: { from, to: addDays(today, 1) } })
      : null,
  ]);
  return new Map(
    lifters.map((lifter) => [lifter.id, { lifter, ran: ran?.get(lifter.id) ?? [], runs: runs?.get(lifter.id) ?? [] }]),
  );
}

export async function loadAutomaticWorld(deps: Deps, caller: Caller): Promise<AutomaticWorld> {
  const friendIds = await friendIdsOf(deps, caller);
  const ids = [caller.athleteId, ...friendIds];
  const [rows, zones] = await Promise.all([
    deps.db.select().from(automaticChallenges).where(inArray(automaticChallenges.athleteId, ids)),
    zonesOf(deps, caller, friendIds),
  ]);
  const today = localDate(deps.now(), zones.get(caller.athleteId) ?? "UTC");
  const switches = rows
    .filter((row) => row.startsOn !== null)
    .toSorted((a, b) => a.updatedAt.getTime() - b.updatedAt.getTime());
  const mine = rows.filter((row) => row.athleteId === caller.athleteId);
  const kinds = new Set(mine.filter((row) => row.startsOn !== null).map((row) => row.kind));
  const entries = await entriesOf(deps, caller, { switches, kinds, today });
  return { today, switches: [...switches, ...mine.filter((row) => row.startsOn === null)], entries, zones };
}
