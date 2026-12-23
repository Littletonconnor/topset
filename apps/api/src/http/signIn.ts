// Every /v1 request needs a bearer token that signs in as an athlete. Without
// one the answer is 401 with a WWW-Authenticate challenge. With Supabase sign-in
// the challenge names Topset's Protected Resource Metadata, which is how an AI
// app finds where to sign in (RFC 0010, part 4). An address that keeps failing
// to sign in is refused before its token is checked; a signed-in lifter's
// requests count against their own limit.
import { createMiddleware } from "hono/factory";
import { callerForToken } from "../services/auth.ts";
import { addToEvent, setAccount } from "../requestEvent.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";
import type { Limiter } from "./requestLimits.ts";

const BEARER = /^Bearer (\S+)$/i;

/** The token in an Authorization header, if it has one. */
export const bearerOf = (header: string | undefined): string | undefined => BEARER.exec(header ?? "")?.[1];

/** Where the Protected Resource Metadata for the MCP resource at /v1 lives. */
export const metadataUrl = (publicUrl: string): string => `${publicUrl}/.well-known/oauth-protected-resource/v1`;

export function signIn(options: Pick<HttpOptions, "deps" | "signIn" | "oauth"> & { readonly limiter: Limiter }) {
  const { limiter } = options;
  const challenge =
    options.oauth === undefined
      ? 'Bearer realm="topset"'
      : `Bearer realm="topset", resource_metadata="${metadataUrl(options.oauth.publicUrl)}"`;
  return createMiddleware<HttpEnv>(async (c, next) => {
    const blocked = limiter.signInWait(c);
    if (blocked > 0) {
      return limiter.refuse(c, blocked, "address");
    }
    const token = bearerOf(c.req.header("authorization"));
    const caller = token === undefined ? null : await callerForToken(options.deps, options.signIn, token);
    if (token === undefined) {
      addToEvent({ sign_in_refusal: "missing" });
    }
    if (caller === null) {
      limiter.failedSignIn(c);
      c.header("WWW-Authenticate", challenge);
      return c.json({ error: "unauthorized", message: "Sign in to Topset to use this." }, 401);
    }
    setAccount(caller.athleteId);
    addToEvent(
      caller.connection === null ? { caller: "app" } : { caller: "ai", ai: caller.connection.client ?? "other" },
    );
    const waitS = limiter.lifter(caller.athleteId);
    if (waitS > 0) {
      return limiter.refuse(c, waitS, "lifter");
    }
    c.set("caller", caller);
    await next();
    return undefined;
  });
}
