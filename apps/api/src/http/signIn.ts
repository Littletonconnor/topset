// Every /v1 request needs a bearer token that signs in as an athlete. Without
// one the answer is 401 with a WWW-Authenticate challenge. With Supabase sign-in
// the challenge names Topset's Protected Resource Metadata, which is how an AI
// app finds where to sign in (RFC 0010, part 4).
import { createMiddleware } from "hono/factory";
import { callerForToken } from "../services/auth.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";

const BEARER = /^Bearer (\S+)$/i;

/** The token in an Authorization header, if it has one. */
export const bearerOf = (header: string | undefined): string | undefined => BEARER.exec(header ?? "")?.[1];

/** Where the Protected Resource Metadata for the MCP resource at /v1 lives. */
export const metadataUrl = (publicUrl: string): string => `${publicUrl}/.well-known/oauth-protected-resource/v1`;

export function signIn(options: Pick<HttpOptions, "deps" | "signIn" | "oauth">) {
  const challenge =
    options.oauth === undefined
      ? 'Bearer realm="topset"'
      : `Bearer realm="topset", resource_metadata="${metadataUrl(options.oauth.publicUrl)}"`;
  return createMiddleware<HttpEnv>(async (c, next) => {
    const token = bearerOf(c.req.header("authorization"));
    const caller = token === undefined ? null : await callerForToken(options.deps, options.signIn, token);
    if (caller === null) {
      c.header("WWW-Authenticate", challenge);
      return c.json({ error: "unauthorized", message: "Sign in to Topset to use this." }, 401);
    }
    c.set("caller", caller);
    await next();
    return undefined;
  });
}
