// /v1/friends/month (RFC 0030, part 8): Friends in last month for the recap.
// Thin: call the service. Mounted under /v1/friends, whose middleware refuses
// an AI's token.
import { Hono } from "hono";
import { friendsMonth } from "../services/friendMonth.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";

export function friendMonthRoutes(options: Pick<HttpOptions, "deps">) {
  const { deps } = options;
  return new Hono<HttpEnv>().get("/month", async (c) => c.json(await friendsMonth(deps, c.get("caller"))));
}
