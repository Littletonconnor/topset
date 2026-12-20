// /v1/friends/runs (RFC 0030, part 10): Ran with asks and links, friends who
// ran near the lifter's run, naming friends on a run, answering and removing.
// Thin: parse, call a service. Mounted under /v1/friends, whose middleware
// refuses an AI's token.
import { Hono } from "hono";
import type { Context } from "hono";
import { RanWithID, SessionID } from "@topset/schema/ids.ts";
import { RanWithAnswer, RanWithSpec } from "@topset/schema/ranWith.ts";
import { isFailure } from "../services/failures.ts";
import type { Failure } from "../services/failures.ts";
import { askRanWith, getRunsTogether, removeRanWith, runNearby } from "../services/ranWith.ts";
import { answerRanWith } from "../services/ranWithAnswer.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";
import { failureStatus } from "./failureStatus.ts";

const refuse = (c: Context<HttpEnv>, refused: Failure) =>
  c.json({ error: refused.error.code, message: refused.error.message }, failureStatus(refused));

const notFound = (c: Context<HttpEnv>) =>
  c.json({ error: "not_found", message: "Topset has nothing at this path." }, 404);

export function ranWithRoutes(options: Pick<HttpOptions, "deps">) {
  const { deps } = options;
  return new Hono<HttpEnv>()
    .get("/runs", async (c) => c.json(await getRunsTogether(deps, c.get("caller"))))
    .get("/runs/:sessionId/nearby", async (c) => {
      const id = SessionID.safeParse(c.req.param("sessionId"));
      if (!id.success) {
        return notFound(c);
      }
      const near = await runNearby(deps, c.get("caller"), id.data);
      return isFailure(near) ? refuse(c, near) : c.json({ friend_ids: near });
    })
    .put("/runs/:sessionId/with", async (c) => {
      const id = SessionID.safeParse(c.req.param("sessionId"));
      const spec = RanWithSpec.safeParse(await c.req.json().catch(() => null));
      if (!id.success || !spec.success) {
        return c.json({ error: "invalid_input", message: "Send a RanWithSpec: 1 to 10 friend ids." }, 400);
      }
      const refused = await askRanWith(deps, c.get("caller"), { sessionId: id.data, friendIds: spec.data.friend_ids });
      return refused === null ? c.json(await getRunsTogether(deps, c.get("caller"))) : refuse(c, refused);
    })
    .post("/runs/asks/:askId/answer", async (c) => {
      const id = RanWithID.safeParse(c.req.param("askId"));
      const answer = RanWithAnswer.safeParse(await c.req.json().catch(() => null));
      if (!id.success || !answer.success) {
        return c.json({ error: "invalid_input", message: "Send a RanWithAnswer: yes true or false." }, 400);
      }
      const refused = await answerRanWith(deps, c.get("caller"), { id: id.data, yes: answer.data.yes });
      return refused === null ? c.json(await getRunsTogether(deps, c.get("caller"))) : refuse(c, refused);
    })
    .delete("/runs/asks/:askId", async (c) => {
      const id = RanWithID.safeParse(c.req.param("askId"));
      if (id.success) {
        await removeRanWith(deps, c.get("caller"), id.data);
      }
      return c.body(null, 204);
    });
}
