// Wires the layers into one app. The only file that sees both http/ and mcp/.
import type { Env } from "./config/env.ts";
import { openDatabase } from "./db/client.ts";
import { createHttpApp } from "./http/app.ts";
import type { OAuthOptions } from "./http/context.ts";
import { keepConnections } from "./keepConnections.ts";
import type { Timing } from "./keepConnections.ts";
import type { Logger } from "./log.ts";
import { mcpHandler } from "./mcp/server.ts";
import { tenths } from "./requestEvent.ts";
import type { SignIn } from "./services/auth.ts";
import { appleRevoker } from "./services/appleSignIn.ts";
import type { AppleRevoker } from "./services/appleSignIn.ts";
import { appStore } from "./services/appStore.ts";
import type { SignInRemover } from "./services/deleteAccount.ts";
import { openConnections } from "./services/health.ts";
import { rehearseReads } from "./services/rehearsal.ts";
import { publishedKeys, supabaseConsentApi, supabaseSignInRemover } from "./services/supabaseAuth.ts";
import { supabaseVerifier } from "./services/supabaseTokens.ts";

type ServerEnv = Pick<
  Env,
  | "DATABASE_URL"
  | "DATABASE_POOL_MAX"
  | "AUTH_MODE"
  | "SUPABASE_URL"
  | "SUPABASE_PUBLISHABLE_KEY"
  | "SUPABASE_SECRET_KEY"
  | "PUBLIC_URL"
  | "OPENAI_APPS_CHALLENGE"
  | "INSTALL_URL"
  | "DEVELOPER_ATHLETE_IDS"
  | "APPLE_TEAM_ID"
  | "APPLE_KEY_ID"
  | "APPLE_SIGN_IN_KEY"
  | "APPLE_CLIENT_ID"
  | "APPLE_WEB_SIGN_IN"
  | "TURNSTILE_SITE_KEY"
>;

/** Ends Apple's grant on Delete account, when the server holds a Sign in with Apple key. */
function appleOf(env: ServerEnv, now: () => Date): AppleRevoker | undefined {
  const { APPLE_TEAM_ID: teamId, APPLE_KEY_ID: keyId, APPLE_SIGN_IN_KEY: privateKey } = env;
  if (teamId === undefined || keyId === undefined || privateKey === undefined) {
    return undefined;
  }
  return appleRevoker({ teamId, keyId, privateKey, clientId: env.APPLE_CLIENT_ID }, now);
}

/** Supabase sign-in and the OAuth pieces AI apps use, or dev sign-in. The env parser has checked the values. */
function signInOf(
  env: ServerEnv,
  logger: Logger,
): { signIn: SignIn; oauth?: OAuthOptions; removeSignIn?: SignInRemover; fetchKeys?: () => Promise<void> } {
  const { SUPABASE_URL: url, SUPABASE_PUBLISHABLE_KEY: key, PUBLIC_URL: publicUrl } = env;
  if (env.AUTH_MODE === "dev") {
    return { signIn: { mode: "dev" } };
  }
  if (url === undefined || key === undefined || publicUrl === undefined) {
    throw new Error("AUTH_MODE=supabase needs SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY and PUBLIC_URL");
  }
  const issuer = `${url.replace(/\/+$/, "")}/auth/v1`;
  const verify = supabaseVerifier({ issuer, keys: publishedKeys(issuer), logger });
  return {
    signIn: { mode: "supabase", verify },
    fetchKeys: verify.fetchKeys,
    oauth: {
      publicUrl: publicUrl.replace(/\/+$/, ""),
      issuer,
      publishableKey: key,
      appleSignIn: env.APPLE_WEB_SIGN_IN === "on",
      ...(env.TURNSTILE_SITE_KEY === undefined ? {} : { turnstileSiteKey: env.TURNSTILE_SITE_KEY }),
      consentApi: supabaseConsentApi(issuer, key),
    },
    ...(env.SUPABASE_SECRET_KEY === undefined
      ? {}
      : { removeSignIn: supabaseSignInRemover(issuer, env.SUPABASE_SECRET_KEY) }),
  };
}

export function createServer(env: ServerEnv, logger: Logger) {
  if (env.AUTH_MODE === "supabase" && env.SUPABASE_SECRET_KEY === undefined) {
    // Delete account still deletes every row; only the Supabase user stays.
    logger.log("warn", "no secret key", { effect: "delete_account_keeps_sign_in" });
  }
  const database = openDatabase({ url: env.DATABASE_URL, poolMax: env.DATABASE_POOL_MAX });
  const deps = { db: database.db, now: () => new Date() };
  const { fetchKeys, ...signIn } = signInOf(env, logger);
  const app = createHttpApp({
    deps,
    ...signIn,
    appStore: appStore(env.APPLE_CLIENT_ID),
    revokeApple: appleOf(env, deps.now),
    openaiChallenge: env.OPENAI_APPS_CHALLENGE,
    installUrl: env.INSTALL_URL,
    logger,
    mcp: mcpHandler(deps, { devSignIn: env.AUTH_MODE === "dev", developers: env.DEVELOPER_ATHLETE_IDS, logger }),
  });
  /**
   * Opens the database connections, runs an open app's reads once on each and
   * fetches the sign-in keys, which the first requests after a deploy would
   * each wait for. Called before the server listens, while the version it replaces still answers. Never throws: without
   * the database or Supabase the server starts anyway and /healthz tells Railway.
   */
  const warmUp = async (): Promise<void> => {
    const started = performance.now();
    const openPool = async () => {
      try {
        await openConnections(deps, env.DATABASE_POOL_MAX);
      } catch (error) {
        logger.log("error", "connections not opened", { err: error });
        return;
      }
      try {
        await rehearseReads(deps, env.DATABASE_POOL_MAX);
      } catch (error) {
        logger.log("warn", "reads not rehearsed", { err: error });
      }
    };
    await Promise.all([openPool(), fetchKeys?.()]);
    logger.log("info", "warmed up", { ms: tenths(performance.now() - started) });
  };
  /** Keeps the connections the warm-up opened open until the server stops. */
  const stayWarm = (timing?: Timing) =>
    keepConnections(
      {
        touch: async () => openConnections(deps, env.DATABASE_POOL_MAX),
        closed: database.closedCount,
        cut: database.cut,
      },
      logger,
      timing,
    );
  return { app, deps, warmUp, stayWarm, close: database.close };
}
