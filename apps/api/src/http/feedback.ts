// /v1/feedback: a lifter's message from Settings › Send feedback, sent
// through the phone's outbox. Thin: parse, call a service.
import { Hono } from "hono";
import { FeedbackSpec } from "@topset/schema/feedback.ts";
import { saveFeedback } from "../services/feedback.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";
import { failureStatus } from "./failureStatus.ts";
import { lifterOnly } from "./lifterOnly.ts";
import { readBody } from "./readBody.ts";

export function feedbackRoutes(options: Pick<HttpOptions, "deps">) {
  const { deps } = options;
  return new Hono<HttpEnv>().use(lifterOnly).put("/:id", async (c) => {
    const spec = await readBody(c, FeedbackSpec);
    if (!spec.success || spec.data.id !== c.req.param("id")) {
      return c.json({ error: "invalid_input", message: "Send a whole FeedbackSpec whose id matches the path." }, 400);
    }
    const refused = await saveFeedback(deps, c.get("caller"), spec.data);
    if (refused !== null) {
      return c.json({ error: refused.error.code, message: refused.error.message }, failureStatus(refused));
    }
    return c.body(null, 204);
  });
}
