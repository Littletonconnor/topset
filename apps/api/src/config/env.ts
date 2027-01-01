// The API's environment, parsed once at start (RFC 0010, part 7). A missing or
// malformed value stops the process with the variable's name, before it serves.
import { z } from "zod";

/** "dev" trusts `Bearer dev_<athlete id>` and exists for local work and tests only. */
export const AuthMode = z.enum(["dev", "supabase"]);

export const Env = z
  .object({
    NODE_ENV: z.enum(["development", "test", "production"]).default("development"),
    PORT: z.coerce.number().int().min(1).max(65_535).default(8787),
    /** Supabase's session pooler (port 5432) in production; Docker locally. */
    DATABASE_URL: z.url(),
    /** A handful is enough for one long-running process (RFC 0010, part 2). */
    DATABASE_POOL_MAX: z.coerce.number().int().min(1).max(20).default(5),
    AUTH_MODE: AuthMode.default("supabase"),
    /** The project's address, https://<ref>.supabase.co. Its Auth issues every token the API accepts. */
    SUPABASE_URL: z.url().optional(),
    /** The project's publishable key. Public: the consent page sends it to Supabase Auth. */
    SUPABASE_PUBLISHABLE_KEY: z.string().startsWith("sb_publishable_").optional(),
    /**
     * The project's secret key. Only Delete account uses it, to remove the
     * lifter's sign-in and every grant their AI apps hold. Unset: the
     * account's data is still deleted, and the sign-in stays.
     */
    SUPABASE_SECRET_KEY: z.string().startsWith("sb_secret_").optional(),
    /**
     * The Sign in with Apple key (Apple Developer › Keys), used only by
     * Delete account to end Apple's grant, as Apple requires. All four or
     * none; unset, the account is still deleted and the grant stays.
     */
    APPLE_TEAM_ID: z
      .string()
      .regex(/^[A-Z0-9]{10}$/, "a 10-character Apple team id")
      .optional(),
    APPLE_KEY_ID: z
      .string()
      .regex(/^[A-Z0-9]{10}$/, "a 10-character key id")
      .optional(),
    /** The .p8 file's whole text, BEGIN and END lines included. */
    APPLE_SIGN_IN_KEY: z.string().includes("BEGIN PRIVATE KEY").optional(),
    /** The app's bundle id. */
    APPLE_CLIENT_ID: z.string().default("app.topset.Topset"),
    /** Where this API is reached, https://mcp.gettopset.app. Names the MCP resource AI apps sign in for. */
    PUBLIC_URL: z.url().optional(),
    /**
     * Athletes whose AI connections may call developer tools such as
     * list_feedback, which reads every lifter's feedback. Comma-separated
     * ath_ ids; empty means nobody.
     */
    DEVELOPER_ATHLETE_IDS: z
      .string()
      .default("")
      .transform((value) =>
        value
          .split(",")
          .map((id) => id.trim())
          .filter((id) => id !== ""),
      )
      .pipe(z.array(z.string().regex(/^ath_[0-9A-HJKMNP-TV-Z]{26}$/, "an athlete id, ath_ and a ULID"))),
    /**
     * The token ChatGPT's plugin directory asks for to prove Topset owns this
     * domain, served at /.well-known/openai-apps-challenge. Public once served;
     * unset, that address answers 404.
     */
    OPENAI_APPS_CHALLENGE: z
      .string()
      .regex(/^[\w.-]{8,512}$/, "the token from ChatGPT's plugin directory")
      .optional(),
    /**
     * Where a link a lifter sent takes someone without Topset: the public TestFlight link, then Topset's
     * App Store page. Unset, those pages open the app and offer nothing to install.
     */
    INSTALL_URL: z
      .url()
      .regex(/^https:\/\/(testflight|apps)\.apple\.com\//, "a TestFlight or App Store link")
      .optional(),
    /**
     * "on" once Supabase's Apple provider has a Services ID and its secret, so
     * the consent page can offer Continue with Apple.
     */
    APPLE_WEB_SIGN_IN: z.enum(["on", "off"]).default("off"),
    /**
     * Cloudflare Turnstile's site key, public once served. Set, the connect page and the app's /sign-in/check run
     * the check that a person is asking before a code is emailed. Its secret half is kept in Supabase, not here.
     */
    TURNSTILE_SITE_KEY: z
      .string()
      .regex(/^[0-9]x[\w-]{10,80}$/, "the site key from Cloudflare's Turnstile page")
      .optional(),
    /** Also writes JSON logs to this file; unset in production, where stdout is collected. */
    LOG_FILE: z.string().min(1).optional(),
    /** The topset-api Sentry project's DSN. Unset: nothing is sent to Sentry, logs still go to stdout. */
    SENTRY_DSN: z.url().optional(),
    /** Set by Railway: the commit being served, which names the Sentry release. */
    RAILWAY_GIT_COMMIT_SHA: z.string().min(7).optional(),
    /** Set by Railway: "production". Names the Sentry environment; NODE_ENV when unset. */
    RAILWAY_ENVIRONMENT_NAME: z.string().min(1).optional(),
  })
  .refine((env) => env.NODE_ENV !== "production" || env.AUTH_MODE !== "dev", {
    error: "AUTH_MODE=dev is refused when NODE_ENV=production",
    path: ["AUTH_MODE"],
  })
  .refine(
    (env) =>
      env.AUTH_MODE !== "supabase" ||
      (env.SUPABASE_URL !== undefined && env.SUPABASE_PUBLISHABLE_KEY !== undefined && env.PUBLIC_URL !== undefined),
    {
      error: "AUTH_MODE=supabase needs SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY and PUBLIC_URL",
      path: ["AUTH_MODE"],
    },
  )
  .refine(
    (env) =>
      [env.APPLE_TEAM_ID, env.APPLE_KEY_ID, env.APPLE_SIGN_IN_KEY].every((value) => value === undefined) ||
      [env.APPLE_TEAM_ID, env.APPLE_KEY_ID, env.APPLE_SIGN_IN_KEY].every((value) => value !== undefined),
    { error: "APPLE_TEAM_ID, APPLE_KEY_ID and APPLE_SIGN_IN_KEY go together", path: ["APPLE_SIGN_IN_KEY"] },
  );

export type AuthMode = z.infer<typeof AuthMode>;
export type Env = z.infer<typeof Env>;

/** Parses the environment or throws one error naming every bad variable. */
export function parseEnv(source: Readonly<Record<string, string | undefined>>): Env {
  const result = Env.safeParse(source);
  if (result.success) {
    return result.data;
  }
  const lines = result.error.issues.map((issue) => `${issue.path.join(".")}: ${issue.message}`);
  throw new Error(`Invalid environment. See apps/api/.env.example.\n${lines.join("\n")}`);
}

/** The process's own environment, parsed. The one place product code reads process.env. */
export function readEnv(): Env {
  return parseEnv(process.env);
}
