// /v1/latest: everything an open app keeps fresh, asked once a minute in place
// of a request for each. Each part goes out with a tag; a phone that sends the
// tag back gets null while that part still reads the same. Thin: parse, call
// the services each part's own route calls.
import { createHash } from "node:crypto";
import { Hono } from "hono";
import type { Context } from "hono";
import type { Latest } from "@topset/schema/latest.ts";
import { LATEST_PARTS, LatestQuery } from "@topset/schema/latestRoutes.ts";
import type { LatestPart } from "@topset/schema/latestRoutes.ts";
import { addToEvent } from "../requestEvent.ts";
import { listConnections } from "../services/connectionPreferences.ts";
import { featuresOf } from "../services/features.ts";
import { getChallenges } from "../services/friendChallengeReads.ts";
import { friendsTab } from "../services/friendReads.ts";
import { listGoals } from "../services/homeLayout.ts";
import { homeInsights } from "../services/insightRows.ts";
import { listProposals } from "../services/proposalList.ts";
import { savedReports } from "../services/savedReports.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";
import { knownChallenges } from "./friendChallengeKinds.ts";
import { lifterOnly } from "./lifterOnly.ts";

const tagOf = (value: unknown): string => createHash("sha256").update(JSON.stringify(value)).digest("hex").slice(0, 16);

/** A part whole, or null in its place when the phone already holds it. */
function part<T>(value: T, held: string | undefined): { tag: string; value: T | null } {
  const tag = tagOf(value);
  return { tag, value: tag === held ? null : value };
}

async function latestFor(c: Context<HttpEnv>, deps: HttpOptions["deps"], held: LatestQuery): Promise<Latest> {
  const caller = c.get("caller");
  const since = held.reports_since === undefined ? null : new Date(held.reports_since);
  const [proposals, connections, reports, goals, insights, friends, challenges, features] = await Promise.all([
    listProposals(deps, caller, { status: "all" }),
    listConnections(deps, caller),
    savedReports(deps, caller, since),
    listGoals(deps, caller),
    homeInsights(deps, caller),
    friendsTab(deps, caller),
    getChallenges(deps, caller),
    featuresOf(deps, caller),
  ]);
  return {
    proposals: part({ proposals }, held.proposals),
    connections: part({ connections }, held.connections),
    reports: part({ reports }, held.reports),
    goals: part({ goals }, held.goals),
    insights: part(insights, held.insights),
    friends: part(friends, held.friends),
    challenges: part(knownChallenges(c, challenges), held.challenges),
    features: part({ features }, held.features),
  };
}

export function latestRoutes(options: Pick<HttpOptions, "deps">) {
  return new Hono<HttpEnv>().use(lifterOnly).get("/", async (c) => {
    const held = LatestQuery.safeParse(c.req.query());
    if (!held.success) {
      return c.json({ error: "invalid_input", message: "Send each tag as the last answer gave it." }, 400);
    }
    const latest = await latestFor(c, options.deps, held.data);
    const changed = LATEST_PARTS.filter((name: LatestPart) => latest[name].value !== null);
    addToEvent({ parts_changed: changed.length });
    return c.json(latest);
  });
}
