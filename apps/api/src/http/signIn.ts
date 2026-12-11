// Every /v1 request needs a bearer token that signs in as an athlete. Without
// one the answer is 401 with a WWW-Authenticate challenge (RFC 0010, part 4).
import { createMiddleware } from "hono/factory";
import { callerForToken } from "../services/auth.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";

const BEARER = /^Bearer (\S+)$/i;

export function signIn(options: Pick<HttpOptions, "deps" | "authMode">) {
  return createMiddleware<HttpEnv>(async (c, next) => {
    const token = BEARER.exec(c.req.header("authorization") ?? "")?.[1];
    const caller = token === undefined ? null : await callerForToken(options.deps, { mode: options.authMode, token });
    if (caller === null) {
      c.header("WWW-Authenticate", 'Bearer realm="topset"');
      return c.json({ error: "unauthorized", message: "Sign in to Topset to use this." }, 401);
    }
    c.set("caller", caller);
    await next();
    return undefined;
  });
}
