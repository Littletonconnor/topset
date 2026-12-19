// ChatGPT's plugin directory proves Topset owns mcp.gettopset.app by reading a
// token it issued at /.well-known/openai-apps-challenge, as plain text and
// nothing else. Without the token the address answers 404.
import { Hono } from "hono";
import type { HttpEnv } from "./context.ts";

export function directoryChallengeRoutes(token: string | undefined) {
  const app = new Hono<HttpEnv>();
  app.get("/.well-known/openai-apps-challenge", (c) => {
    c.header("Cache-Control", "no-store");
    return token === undefined ? c.text("Not found", 404) : c.text(token);
  });
  return app;
}
