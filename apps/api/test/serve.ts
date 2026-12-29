// Serves the whole app on a free port, so tests call it over real HTTP.
import type { AddressInfo } from "node:net";
import { serve } from "@hono/node-server";
import { createHttpApp } from "../src/http/app.ts";
import type { OAuthOptions } from "../src/http/context.ts";
import type { RequestLimits } from "../src/http/requestLimits.ts";
import { silentLogger } from "../src/log.ts";
import type { Logger } from "../src/log.ts";
import { mcpHandler } from "../src/mcp/server.ts";
import { ROOMY_READS } from "./mcpClient.ts";
import type { SignIn } from "../src/services/auth.ts";
import type { Deps } from "../src/services/caller.ts";
import { testAppStore } from "./appleSigned.ts";
import type { AppleRevoker } from "../src/services/appleSignIn.ts";
import type { SignInRemover } from "../src/services/deleteAccount.ts";

/** Room for a whole suite: every test file calls from one address as one or two lifters. */
export const ROOMY_LIMITS: RequestLimits = {
  anonymousPerMinute: 100_000,
  lifterPerMinute: 100_000,
  maxBodyBytes: 1_000_000,
};

export interface Served {
  readonly url: string;
  /** Every endpoint the app serves, as "METHOD /path"; middleware is left out. */
  readonly routes: readonly string[];
  readonly close: () => Promise<void>;
}

export async function serveApp(
  deps: Deps,
  logger: Logger = silentLogger,
  options: {
    readonly readsPerMinute?: number;
    readonly signIn?: SignIn;
    /** Removes a lifter's Supabase sign-in on Delete account. */
    readonly removeSignIn?: SignInRemover;
    /** Ends Apple's grant on Delete account. */
    readonly revokeApple?: AppleRevoker;
    readonly oauth?: OAuthOptions;
    /** Athletes whose connections see developer tools, as DEVELOPER_ATHLETE_IDS names them. */
    readonly developers?: readonly string[];
    /** Where Get Topset goes, as INSTALL_URL sets it. */
    readonly installUrl?: string;
    /** The request ceilings. Absent: room for whole suites from one address. */
    readonly limits?: RequestLimits;
  } = {},
): Promise<Served> {
  const signIn = options.signIn ?? { mode: "dev" };
  const app = createHttpApp({
    deps,
    signIn,
    ...(options.oauth === undefined ? {} : { oauth: options.oauth }),
    ...(options.removeSignIn === undefined ? {} : { removeSignIn: options.removeSignIn }),
    revokeApple: options.revokeApple,
    installUrl: options.installUrl,
    appStore: testAppStore,
    logger,
    limits: options.limits ?? ROOMY_LIMITS,
    mcp: mcpHandler(deps, {
      devSignIn: signIn.mode === "dev",
      readsPerMinute: options.readsPerMinute ?? ROOMY_READS,
      developers: options.developers ?? [],
      logger,
    }),
  });
  // Middleware takes (c, next); an endpoint takes (c).
  const routes = app.routes.filter((route) => route.handler.length < 2).map((route) => `${route.method} ${route.path}`);
  return new Promise((resolve) => {
    const server = serve({ fetch: app.fetch, port: 0, hostname: "127.0.0.1" }, (info: AddressInfo) => {
      resolve({
        url: `http://127.0.0.1:${info.port}`,
        routes,
        close: async () =>
          new Promise<void>((done) => {
            server.close(() => {
              done();
            });
          }),
      });
    });
  });
}
