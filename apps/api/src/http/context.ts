// What every route can read: the services' dependencies, the logger, and,
// behind the sign-in middleware, the caller.
import type { Logger } from "../log.ts";
import type { SignIn } from "../services/auth.ts";
import type { Caller, Deps } from "../services/caller.ts";
import type { ConsentApi } from "../services/consent.ts";

/** Where AI apps sign in, when Supabase Auth runs sign-in. Absent in dev mode. */
export interface OAuthOptions {
  /** https://mcp.gettopset.app: this API's own address. The MCP resource is its /v1. */
  readonly publicUrl: string;
  /** https://<ref>.supabase.co/auth/v1 */
  readonly issuer: string;
  readonly publishableKey: string;
  readonly consentApi: ConsentApi;
}

export interface HttpOptions {
  readonly deps: Deps;
  readonly signIn: SignIn;
  readonly oauth?: OAuthOptions;
  readonly logger: Logger;
  /** The MCP endpoint, called with the signed-in caller. Passed in, because http/ may not import mcp/. */
  readonly mcp: (request: Request, caller: Caller) => Promise<Response>;
}

export interface HttpEnv {
  Variables: { caller: Caller };
}
