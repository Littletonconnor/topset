// /v1/friends/lifts: friends' last 6 months on one lift, for History.
// Thin: parse, call the service. Mounted under /v1/friends, whose middleware
// refuses an AI's token.
import { FriendLiftsQuery } from "@topset/schema/friendLifts.ts";
import { CatalogExerciseID } from "@topset/schema/ids.ts";
import { Hono } from "hono";
import { friendLifts } from "../services/friendLifts.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";

export function friendLiftRoutes(options: Pick<HttpOptions, "deps">) {
  const { deps } = options;
  return new Hono<HttpEnv>().get("/lifts/:exerciseId", async (c) => {
    const id = CatalogExerciseID.safeParse(c.req.param("exerciseId"));
    const query = FriendLiftsQuery.safeParse(c.req.query());
    return id.success && query.success
      ? c.json(await friendLifts(deps, c.get("caller"), { exerciseId: id.data, friendId: query.data.friend_id }))
      : c.json({ error: "not_found", message: "Topset has nothing at this path." }, 404);
  });
}
