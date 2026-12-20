// The route sweep's cases for the Ran with routes. Each call logs a fresh run
// for whoever needs one, so every ask and answer is new.
import { CatalogExerciseID, SessionExerciseID, SessionID, SetID } from "@topset/schema/ids.ts";
import type { AthleteID, RanWithID } from "@topset/schema/ids.ts";
import { RunNearby, RunsTogether } from "@topset/schema/ranWith.ts";
import { userCaller } from "../src/services/caller.ts";
import { newId } from "../src/services/ids.ts";
import { saveSession } from "../src/services/logSession.ts";
import { askRanWith, getRunsTogether } from "../src/services/ranWith.ts";
import { listSessions } from "../src/services/sessions.ts";
import type { SweepContext } from "./sweepCases.ts";
import { friendOf } from "./sweepFriendRoutes.ts";
import type { RouteCase } from "./sweepRoutes.ts";

const json = (ctx: SweepContext) => ({ ...ctx.headers, "content-type": "application/json" });

/** A 5 km outdoor run for `who` on the seed's Wednesday. */
async function runFor(ctx: SweepContext, who: AthleteID): Promise<SessionID> {
  const caller = userCaller(who);
  const [session] = await listSessions(ctx.deps, caller, { from: "2026-12-01", to: "2026-12-31" });
  const [first] = session?.exercises ?? [];
  const [set] = first?.sets ?? [];
  if (session === undefined || first === undefined || set === undefined) {
    throw new Error("week3 seeds sessions");
  }
  const id = newId("ses", SessionID);
  const exercise = {
    ...first,
    id: newId("sex", SessionExerciseID),
    exercise_id: CatalogExerciseID.parse("outdoor-run"),
  };
  const run = { ...set, id: newId("set", SetID), type: "working" as const, load_lb: null, reps: null, rpe: null };
  const refused = await saveSession(ctx.deps, caller, {
    ...session,
    id,
    local_date: "2026-12-16",
    started_at: "2026-12-16T07:00:00.000Z",
    exercises: [{ ...exercise, sets: [{ ...run, position: 1, duration_s: 1800, distance_m: 5000, planned: null }] }],
  });
  if (refused !== null) {
    throw new Error(`Sweep setup could not log a run: ${refused.error.message}`);
  }
  return id;
}

/** An ask from the sweep lifter's friend to the sweep lifter, on a fresh run. */
async function askFor(ctx: SweepContext): Promise<RanWithID> {
  const pal = await friendOf(ctx);
  const sessionId = await runFor(ctx, pal.id);
  await askRanWith(ctx.deps, userCaller(pal.id), { sessionId, friendIds: [ctx.athleteId] });
  const { asks } = await getRunsTogether(ctx.deps, userCaller(ctx.athleteId));
  const ask = asks.find((a) => a.from_id === pal.id);
  if (ask === undefined) {
    throw new Error("Sweep setup could not ask");
  }
  return ask.id;
}

export const RAN_WITH_ROUTE_CASES: Readonly<Record<string, RouteCase>> = {
  "GET /v1/friends/runs": {
    budget: "mcp_read",
    status: 200,
    output: RunsTogether,
    signedIn: true,
    make: (ctx) => new Request(`${ctx.url}/v1/friends/runs`, { headers: ctx.headers }),
  },
  "GET /v1/friends/runs/:sessionId/nearby": {
    budget: "mcp_read",
    status: 200,
    output: RunNearby,
    signedIn: true,
    make: async (ctx) => {
      const id = await runFor(ctx, ctx.athleteId);
      return new Request(`${ctx.url}/v1/friends/runs/${id}/nearby`, { headers: ctx.headers });
    },
  },
  "PUT /v1/friends/runs/:sessionId/with": {
    budget: "sync_push",
    status: 200,
    output: RunsTogether,
    signedIn: true,
    make: async (ctx) => {
      const [id, pal] = await Promise.all([runFor(ctx, ctx.athleteId), friendOf(ctx)]);
      return new Request(`${ctx.url}/v1/friends/runs/${id}/with`, {
        method: "PUT",
        headers: json(ctx),
        body: JSON.stringify({ friend_ids: [pal.id] }),
      });
    },
  },
  "POST /v1/friends/runs/asks/:askId/answer": {
    budget: "sync_push",
    status: 200,
    output: RunsTogether,
    signedIn: true,
    make: async (ctx) => {
      const id = await askFor(ctx);
      return new Request(`${ctx.url}/v1/friends/runs/asks/${id}/answer`, {
        method: "POST",
        headers: json(ctx),
        body: JSON.stringify({ yes: true }),
      });
    },
  },
  "DELETE /v1/friends/runs/asks/:askId": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    make: async (ctx) => {
      const id = await askFor(ctx);
      return new Request(`${ctx.url}/v1/friends/runs/asks/${id}`, { method: "DELETE", headers: ctx.headers });
    },
  },
};
