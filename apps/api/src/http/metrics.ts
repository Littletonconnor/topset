// /v1/metrics: body metrics the phone reads from Apple Health. Thin: parse,
// call a service, reply.
import { Hono } from "hono";
import { MetricBatch } from "@topset/schema/body.ts";
import { saveMetrics } from "../services/metrics.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";

export function metricRoutes(options: Pick<HttpOptions, "deps">) {
  const { deps } = options;
  return new Hono<HttpEnv>().post("/", async (c) => {
    const body: unknown = await c.req.json().catch(() => null);
    const batch = MetricBatch.safeParse(body);
    if (!batch.success) {
      return c.json({ error: "invalid_input", message: "Send a MetricBatch: a provider and 1 to 500 metrics." }, 400);
    }
    await saveMetrics(deps, c.get("caller"), batch.data);
    return c.body(null, 204);
  });
}
