// /v1/links: the phone gives a link its picture, and makes a link to a
// workout or a PR. Thin: parse, call a service. An AI's token is refused.
import { Hono } from "hono";
import type { Context } from "hono";
import { PhotoSpec } from "@topset/schema/friendPhotos.ts";
import { FriendCode } from "@topset/schema/friends.ts";
import { WorkoutLinkSpec } from "@topset/schema/sharedLinks.ts";
import type { Failure } from "../services/failures.ts";
import { normalCode } from "../services/friendLinks.ts";
import { putLinkPicture } from "../services/linkPictures.ts";
import { putWorkoutLink } from "../services/workoutLinks.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";
import { failureStatus } from "./failureStatus.ts";
import { lifterOnly } from "./lifterOnly.ts";
import { readBody } from "./readBody.ts";

const answer = (c: Context<HttpEnv>, refused: Failure | null) =>
  refused === null
    ? c.body(null, 204)
    : c.json({ error: refused.error.code, message: refused.error.message }, failureStatus(refused));

const notFound = (c: Context<HttpEnv>) =>
  c.json({ error: "not_found", message: "Topset has nothing at this path." }, 404);

export function sharedLinkRoutes(options: Pick<HttpOptions, "deps">) {
  const { deps } = options;
  return new Hono<HttpEnv>()
    .use(lifterOnly)
    .put("/:code/picture", async (c) => {
      const code = FriendCode.safeParse(c.req.param("code"));
      const spec = await readBody(c, PhotoSpec);
      if (!code.success) {
        return notFound(c);
      }
      return spec.success
        ? answer(c, await putLinkPicture(deps, c.get("caller"), { code: normalCode(code.data), spec: spec.data }))
        : c.json({ error: "invalid_input", message: "Send jpeg_base64, a JPEG of at most 200 KB." }, 400);
    })
    .put("/:code/workout", async (c) => {
      const code = FriendCode.safeParse(c.req.param("code"));
      const spec = await readBody(c, WorkoutLinkSpec);
      if (!code.success) {
        return notFound(c);
      }
      return spec.success
        ? answer(c, await putWorkoutLink(deps, c.get("caller"), { code: normalCode(code.data), spec: spec.data }))
        : c.json({ error: "invalid_input", message: "Send a WorkoutLinkSpec with the workout's words." }, 400);
    });
}
