// What every route can read: the services' dependencies, the logger, and,
// behind the sign-in middleware, the caller.
import type { AuthMode } from "../config/env.ts";
import type { Logger } from "../log.ts";
import type { Caller, Deps } from "../services/caller.ts";

export interface HttpOptions {
  readonly deps: Deps;
  readonly authMode: AuthMode;
  readonly logger: Logger;
  /** The MCP endpoint, called with the signed-in caller. Passed in, because http/ may not import mcp/. */
  readonly mcp: (request: Request, caller: Caller) => Promise<Response>;
}

export interface HttpEnv {
  Variables: { caller: Caller };
}
