// /v1/metrics: body metrics the phone reads from Apple Health or the
// lifter types, and all of them back for a phone they sign in on. Thin: parse,
// call a service, reply.
import { Hono } from "hono";
import { MetricBatch } from "@topset/schema/body.ts";
import { listMetrics, saveMetrics } from "../services/metrics.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";
import { lifterOnly } from "./lifterOnly.ts";
import { readBody } from "./readBody.ts";

export function metricRoutes(options: Pick<HttpOptions, "deps">) {
  const { deps } = options;
  return new Hono<HttpEnv>()
    .get("/", lifterOnly, async (c) => c.json(await listMetrics(deps, c.get("caller"))))
    .post("/", async (c) => {
      const batch = await readBody(c, MetricBatch);
      if (!batch.success) {
        return c.json({ error: "invalid_input", message: "Send a MetricBatch: a provider and 1 to 500 metrics." }, 400);
      }
      await saveMetrics(deps, c.get("caller"), batch.data);
      return c.body(null, 204);
    });
}
