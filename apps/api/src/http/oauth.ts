// How AI apps connect: the Protected Resource Metadata that points them at
// Supabase Auth, and Topset's consent page with the two calls it makes.
// Served only with Supabase sign-in; dev mode has no OAuth.
import { Hono } from "hono";
import { AuthorizationID, ConsentDecision } from "@topset/schema/oauth.ts";
import type { ProtectedResourceMetadata } from "@topset/schema/oauth.ts";
import { athleteIdForUser, claimsForToken } from "../services/auth.ts";
import type { SignIn } from "../services/auth.ts";
import { userCaller } from "../services/caller.ts";
import { consentDetails, decideConsent } from "../services/consent.ts";
import { isFailure } from "../services/failures.ts";
import { consentPage } from "./consentPage.ts";
import type { HttpOptions, OAuthOptions } from "./context.ts";
import { failureStatus } from "./failureStatus.ts";
import { bearerOf } from "./signIn.ts";
import { readBody } from "./readBody.ts";

const signedOut = { error: "unauthorized", message: "Sign in to Topset to connect your AI." } as const;

/** The page's own calls carry the lifter's Supabase token. An AI's token can't approve anything. */
async function lifterOf(signIn: SignIn, header: string | undefined) {
  const token = bearerOf(header);
  const claims = token === undefined ? null : await claimsForToken(signIn, token);
  if (token === undefined || claims?.clientId !== null) {
    return null;
  }
  return { caller: userCaller(athleteIdForUser(claims.sub)), token, email: claims.email };
}

function metadataOf(oauth: OAuthOptions): ProtectedResourceMetadata {
  return {
    resource: `${oauth.publicUrl}/v1`,
    authorization_servers: [oauth.issuer],
    bearer_methods_supported: ["header"],
    resource_name: "Topset",
  };
}

export function oauthRoutes(options: Pick<HttpOptions, "deps" | "signIn"> & { readonly oauth: OAuthOptions }) {
  const { deps, oauth } = options;
  const metadata = metadataOf(oauth);
  const page = consentPage({
    issuer: oauth.issuer,
    publishableKey: oauth.publishableKey,
    appleSignIn: oauth.appleSignIn,
    ...(oauth.turnstileSiteKey === undefined ? {} : { turnstileSiteKey: oauth.turnstileSiteKey }),
  });
  const app = new Hono();

  app.get("/.well-known/oauth-protected-resource", (c) => c.json(metadata));
  app.get("/.well-known/oauth-protected-resource/v1", (c) => c.json(metadata));
  app.get("/oauth/consent", (c) => {
    c.header("Cache-Control", "no-store");
    c.header("Content-Security-Policy", page.policy);
    return c.html(page.html);
  });

  app.get("/oauth/consent/:id", async (c) => {
    const lifter = await lifterOf(options.signIn, c.req.header("authorization"));
    if (lifter === null) {
      return c.json(signedOut, 401);
    }
    const id = AuthorizationID.safeParse(c.req.param("id"));
    if (!id.success) {
      return c.json({ error: "invalid_input", message: "That is not an authorization id." }, 400);
    }
    const result = await consentDetails(deps, lifter.caller, {
      api: oauth.consentApi,
      userToken: lifter.token,
      email: lifter.email,
      authorizationId: id.data,
    });
    return isFailure(result) ? c.json(result, failureStatus(result)) : c.json(result);
  });
  app.post("/oauth/consent", async (c) => {
    const lifter = await lifterOf(options.signIn, c.req.header("authorization"));
    if (lifter === null) {
      return c.json(signedOut, 401);
    }
    const decision = await readBody(c, ConsentDecision);
    if (!decision.success) {
      return c.json({ error: "invalid_input", message: "Send the authorization id, approve and scopes." }, 400);
    }
    const result = await decideConsent(deps, lifter.caller, {
      api: oauth.consentApi,
      userToken: lifter.token,
      decision: decision.data,
    });
    return isFailure(result) ? c.json(result, failureStatus(result)) : c.json(result);
  });
  return app;
}
