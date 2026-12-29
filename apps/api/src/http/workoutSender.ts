// /v1/friends/senders/<code>: who sent a workout link, and asking them to be
// friends. Part of friends.ts, which refuses an AI's token first.
import { Hono } from "hono";
import type { Context } from "hono";
import { FriendCode } from "@topset/schema/friends.ts";
import { isFailure } from "../services/failures.ts";
import type { Failure } from "../services/failures.ts";
import { askWorkoutSender, getWorkoutSender } from "../services/workoutSender.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";
import { failureStatus } from "./failureStatus.ts";

const refuse = (c: Context<HttpEnv>, refused: Failure) =>
  c.json({ error: refused.error.code, message: refused.error.message }, failureStatus(refused));

const notFound = (c: Context<HttpEnv>) =>
  c.json({ error: "not_found", message: "Topset has nothing at this path." }, 404);

export function workoutSenderRoutes(options: Pick<HttpOptions, "deps">) {
  const { deps } = options;
  return new Hono<HttpEnv>()
    .get("/senders/:code", async (c) => {
      const code = FriendCode.safeParse(c.req.param("code"));
      if (!code.success) {
        return notFound(c);
      }
      const sender = await getWorkoutSender(deps, c.get("caller"), code.data);
      return isFailure(sender) ? refuse(c, sender) : c.json(sender);
    })
    .put("/senders/:code", async (c) => {
      const code = FriendCode.safeParse(c.req.param("code"));
      if (!code.success) {
        return notFound(c);
      }
      const refused = await askWorkoutSender(deps, c.get("caller"), code.data);
      return refused === null ? c.body(null, 204) : refuse(c, refused);
    });
}
