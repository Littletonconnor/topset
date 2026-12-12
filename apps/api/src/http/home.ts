// /v1/home/layout, /v1/goals, /v1/insights and /v1/suppressions: Home in step
// between the phone and the API. The lifter's layout, goals and
// actions on insights come up through the outbox; insights come down. Thin:
// parse, call a service.
import { Hono } from "hono";
import { HomeLayoutSpec } from "@topset/schema/home.ts";
import { InsightID, SuppressionID } from "@topset/schema/ids.ts";
import { InsightEventSpec } from "@topset/schema/insight.ts";
import { LifterGoalSpec } from "@topset/schema/lifterGoal.ts";
import { getHomeLayout, listGoals, putGoal, putHomeLayout } from "../services/homeLayout.ts";
import { liftSuppression, recordInsightEvent } from "../services/insightEvents.ts";
import { activeSuppressions, liveInsights, toInsight } from "../services/insightRows.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";
import { lifterOnly } from "./lifterOnly.ts";

const body = async (c: { req: { json: () => Promise<unknown> } }): Promise<unknown> => c.req.json().catch(() => null);

export function homeRoutes(options: Pick<HttpOptions, "deps">) {
  const { deps } = options;
  return new Hono<HttpEnv>()
    .use(lifterOnly)
    .get("/layout", async (c) => {
      const layout = await getHomeLayout(deps, c.get("caller"));
      return layout === null ? c.json({ error: "not_found" }, 404) : c.json(layout);
    })
    .put("/layout", async (c) => {
      const spec = HomeLayoutSpec.safeParse(await body(c));
      if (!spec.success) {
        return c.json({ error: "invalid_input", message: "Send a whole HomeLayoutSpec." }, 400);
      }
      await putHomeLayout(deps, c.get("caller"), spec.data);
      return c.body(null, 204);
    });
}

export function goalRoutes(options: Pick<HttpOptions, "deps">) {
  const { deps } = options;
  return new Hono<HttpEnv>()
    .use(lifterOnly)
    .get("/", async (c) => c.json({ goals: await listGoals(deps, c.get("caller")) }))
    .put("/:id", async (c) => {
      const spec = LifterGoalSpec.safeParse(await body(c));
      if (!spec.success || spec.data.id !== c.req.param("id")) {
        return c.json(
          { error: "invalid_input", message: "Send a whole LifterGoalSpec whose id matches the path." },
          400,
        );
      }
      await putGoal(deps, c.get("caller"), spec.data);
      return c.body(null, 204);
    });
}

export function insightRoutes(options: Pick<HttpOptions, "deps">) {
  const { deps } = options;
  return new Hono<HttpEnv>()
    .use(lifterOnly)
    .get("/", async (c) => {
      const caller = c.get("caller");
      const [rows, suppressions] = await Promise.all([liveInsights(deps, caller), activeSuppressions(deps, caller)]);
      return c.json({ insights: rows.map(toInsight), suppressions });
    })
    .post("/:id/events", async (c) => {
      const id = InsightID.safeParse(c.req.param("id"));
      const event = InsightEventSpec.safeParse(await body(c));
      if (!id.success || !event.success) {
        return c.json({ error: "invalid_input", message: "Send a whole InsightEventSpec." }, 400);
      }
      const refused = await recordInsightEvent(deps, c.get("caller"), { insightId: id.data, event: event.data });
      return refused === null ? c.body(null, 204) : c.json({ error: "not_found", message: refused.error.message }, 404);
    });
}

export function suppressionRoutes(options: Pick<HttpOptions, "deps">) {
  const { deps } = options;
  return new Hono<HttpEnv>().use(lifterOnly).delete("/:id", async (c) => {
    const id = SuppressionID.safeParse(c.req.param("id"));
    if (id.success) {
      await liftSuppression(deps, c.get("caller"), id.data);
    }
    return c.body(null, 204);
  });
}
