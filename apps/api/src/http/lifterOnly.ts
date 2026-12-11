// Routes only the lifter may call, from the app. An AI connection's token is
// refused here: it reads and proposes through its own MCP tools instead.
import { createMiddleware } from "hono/factory";
import type { HttpEnv } from "./context.ts";

/** Deciding drafts, undoing and syncing programs belong to the lifter in the app. */
export const lifterOnly = createMiddleware<HttpEnv>(async (c, next) => {
  if (c.get("caller").actor.kind === "ai") {
    return c.json({ error: "forbidden", message: "Only the lifter can do this, in the app." }, 403);
  }
  await next();
  return undefined;
});
