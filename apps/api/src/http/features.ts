// GET /v1/features: the features turned on for the lifter. GET /features: those on for everyone, for a phone
// with no account. Thin: each calls a service.
import { Hono } from "hono";
import { featureList, featuresForEveryone } from "../services/features.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";
import { lifterOnly } from "./lifterOnly.ts";

export function featureRoutes(options: Pick<HttpOptions, "deps">) {
  return new Hono<HttpEnv>()
    .use(lifterOnly)
    .get("/", async (c) => c.json(await featureList(options.deps, c.get("caller"))));
}

export function openFeatureRoutes(options: Pick<HttpOptions, "deps">) {
  return new Hono<HttpEnv>().get("/features", async (c) => c.json(await featuresForEveryone(options.deps)));
}
