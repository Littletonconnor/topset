// Routes only the lifter may call, from the app. An AI connection's token is
// refused here: it reads and proposes through its own MCP tools instead.
import type { Context } from "hono";
import { createMiddleware } from "hono/factory";
import type { HttpEnv } from "./context.ts";

const isAi = (c: Context<HttpEnv>): boolean => c.get("caller").actor.kind === "ai";

const refuse = (c: Context<HttpEnv>) =>
  c.json({ error: "forbidden", message: "Only the lifter can do this, in the app." }, 403);

/** Deciding drafts, undoing and syncing programs belong to the lifter in the app. */
export const lifterOnly = createMiddleware<HttpEnv>(async (c, next) => {
  if (isAi(c)) {
    return refuse(c);
  }
  await next();
  return undefined;
});

/** The same for everything under /v1 but /v1 itself, which is MCP. app.ts puts it ahead of every route. */
export const lifterOnlyButMcp = createMiddleware<HttpEnv>(async (c, next) => {
  if (c.req.path !== "/v1" && isAi(c)) {
    return refuse(c);
  }
  await next();
  return undefined;
});
