// The route sweep's cases for Home: the layout, goals, insights and the
// lifter's actions on them. Part of ROUTE_CASES in sweepRoutes.ts.
import { FeatureList } from "@topset/schema/features.ts";
import { HomeLayout } from "@topset/schema/home.ts";
import { InsightID, LifterGoalID, SuppressionID } from "@topset/schema/ids.ts";
import { InsightList } from "@topset/schema/insight.ts";
import { Latest } from "@topset/schema/latest.ts";
import { LifterGoalList } from "@topset/schema/lifterGoal.ts";
import { insights } from "../src/db/home.ts";
import { newId } from "../src/services/ids.ts";
import { connectAi } from "./aiConnection.ts";
import type { SweepContext } from "./sweepCases.ts";
import type { RouteCase } from "./sweepRoutes.ts";

const json = (ctx: SweepContext) => ({ ...ctx.headers, "content-type": "application/json" });

const LAYOUT = {
  items: [
    { kind: "ai_stack", id: "ai", size: "medium" },
    { kind: "widget", id: "w1", size: "small", widget: { type: "week", exercise_id: null, goal_id: null } },
  ],
  edited_at: null,
  cadences: ["weekly", "end_of_block"],
};

const GOAL_ID = LifterGoalID.parse("gol_01JQ0000000000000000000001");
const GOAL = {
  id: GOAL_ID,
  target: { kind: "e1rm", exercise_id: "deadlift", load_lb: 315 },
  by: null,
  status: "active",
  reached_at: null,
};

/** An insight from a fresh connection, written straight to the table: the route under test is the lifter's. */
async function seededInsight(ctx: SweepContext): Promise<string> {
  const caller = await connectAi(ctx.deps, ctx.athleteId);
  if (caller.connection === null) {
    throw new Error("connectAi makes a connection");
  }
  const id = newId("ins", InsightID);
  const now = ctx.deps.now();
  await ctx.deps.db.insert(insights).values({
    id,
    athleteId: ctx.athleteId,
    createdAt: now,
    createdBy: caller.actor,
    updatedAt: now,
    updatedBy: caller.actor,
    connectionId: caller.connection.connectionId,
    author: caller.actor.name,
    template: "question",
    topic: { kind: "exercise", id: "bench-press" },
    lifecycle: { kind: "persistent" },
    headline: "How did your shoulder feel on bench?",
    figures: [],
    question: { answers: ["Better", "Same", "Worse"], answer: null, answered_at: null },
    // Resolved, so the sweep's many seeded insights leave the AI stack free for the tool cases.
    status: "resolved",
  });
  return id;
}

export const HOME_ROUTE_CASES: Readonly<Record<string, RouteCase>> = {
  "GET /v1/latest": {
    budget: "mcp_read",
    status: 200,
    output: Latest,
    signedIn: true,
    make: (ctx) => new Request(`${ctx.url}/v1/latest`, { headers: ctx.headers }),
  },
  "GET /features": {
    budget: "mcp_read",
    status: 200,
    output: FeatureList,
    signedIn: false,
    make: (ctx) => new Request(`${ctx.url}/features`),
  },
  "GET /v1/features": {
    budget: "mcp_read",
    status: 200,
    output: FeatureList,
    signedIn: true,
    make: (ctx) => new Request(`${ctx.url}/v1/features`, { headers: ctx.headers }),
  },
  "PUT /v1/home/layout": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    make: (ctx) =>
      new Request(`${ctx.url}/v1/home/layout`, { method: "PUT", headers: json(ctx), body: JSON.stringify(LAYOUT) }),
  },
  "GET /v1/home/layout": {
    budget: "mcp_read",
    status: 200,
    output: HomeLayout,
    signedIn: true,
    make: async (ctx) => {
      await fetch(`${ctx.url}/v1/home/layout`, { method: "PUT", headers: json(ctx), body: JSON.stringify(LAYOUT) });
      return new Request(`${ctx.url}/v1/home/layout`, { headers: ctx.headers });
    },
  },
  "PUT /v1/goals/:id": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    make: (ctx) =>
      new Request(`${ctx.url}/v1/goals/${GOAL_ID}`, { method: "PUT", headers: json(ctx), body: JSON.stringify(GOAL) }),
  },
  "GET /v1/goals": {
    budget: "mcp_read",
    status: 200,
    output: LifterGoalList,
    signedIn: true,
    make: (ctx) => new Request(`${ctx.url}/v1/goals`, { headers: ctx.headers }),
  },
  "GET /v1/insights": {
    budget: "mcp_read",
    status: 200,
    output: InsightList,
    signedIn: true,
    make: (ctx) => new Request(`${ctx.url}/v1/insights`, { headers: ctx.headers }),
  },
  "POST /v1/insights/:id/events": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    make: async (ctx) => {
      const id = await seededInsight(ctx);
      const body = JSON.stringify({
        id: "sweep-event-1",
        kind: "answered",
        answer: "Better",
        at: ctx.deps.now().toISOString(),
      });
      return new Request(`${ctx.url}/v1/insights/${id}/events`, { method: "POST", headers: json(ctx), body });
    },
  },
  "DELETE /v1/suppressions/:id": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    make: (ctx) =>
      new Request(`${ctx.url}/v1/suppressions/${newId("sup", SuppressionID)}`, {
        method: "DELETE",
        headers: ctx.headers,
      }),
  },
};
