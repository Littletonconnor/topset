// GET /v1/features: the features turned on for the lifter. Thin: calls a service.
import { Hono } from "hono";
import { featuresOf } from "../services/features.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";
import { lifterOnly } from "./lifterOnly.ts";

export function featureRoutes(options: Pick<HttpOptions, "deps">) {
  return new Hono<HttpEnv>()
    .use(lifterOnly)
    .get("/", async (c) => c.json({ features: await featuresOf(options.deps, c.get("caller")) }));
}
