// What every route can read: the services' dependencies, the logger, and,
// behind the sign-in middleware, the caller.
import type { Logger } from "../log.ts";
import type { AppleRevoker } from "../services/appleSignIn.ts";
import type { AppStore } from "../services/appStore.ts";
import type { SignIn } from "../services/auth.ts";
import type { Caller, Deps } from "../services/caller.ts";
import type { ConsentApi } from "../services/consent.ts";
import type { SignInRemover } from "../services/deleteAccount.ts";
import type { RequestLimits } from "./requestLimits.ts";

/** Where AI apps sign in, when Supabase Auth runs sign-in. Absent in dev mode. */
export interface OAuthOptions {
  /** https://mcp.gettopset.app: this API's own address. The MCP resource is its /v1. */
  readonly publicUrl: string;
  /** https://<ref>.supabase.co/auth/v1 */
  readonly issuer: string;
  readonly publishableKey: string;
  /** The consent page offers Continue with Apple. */
  readonly appleSignIn: boolean;
  /** Turnstile's public key. Set, the pages can run the check that a person asked for a code (personCheck.ts). */
  readonly turnstileSiteKey?: string;
  readonly consentApi: ConsentApi;
}

export interface HttpOptions {
  readonly deps: Deps;
  readonly signIn: SignIn;
  readonly oauth?: OAuthOptions;
  readonly logger: Logger;
  /** Removes a lifter's Supabase sign-in when they delete their account. Absent in dev mode, or without the secret key. */
  readonly removeSignIn?: SignInRemover;
  /** Ends Apple's Sign in with Apple grant on Delete account. Absent without the server's Apple key. */
  readonly revokeApple?: AppleRevoker | undefined;
  /** Checks what Apple signs about subscriptions. */
  readonly appStore: AppStore;
  /** The MCP endpoint, called with the signed-in caller. Passed in, because http/ may not import mcp/. */
  readonly mcp: (request: Request, caller: Caller) => Promise<Response>;
  /** ChatGPT's domain check token, served at /.well-known/openai-apps-challenge. */
  readonly openaiChallenge?: string | undefined;
  /** Where Get Topset on a sent link goes: TestFlight, then the App Store. Absent: the page opens the app instead. */
  readonly installUrl?: string | undefined;
  /** The ceilings on bodies and request rates. Absent: REQUEST_LIMITS in requestLimits.ts. */
  readonly limits?: RequestLimits;
}

export interface HttpEnv {
  Variables: { caller: Caller };
}
