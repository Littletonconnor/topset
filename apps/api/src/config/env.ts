// The API's environment, parsed once at start (RFC 0011, part 4). A missing or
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
    /** Also writes JSON logs to this file; unset in production, where stdout is collected. */
    LOG_FILE: z.string().min(1).optional(),
  })
  .refine((env) => env.NODE_ENV !== "production" || env.AUTH_MODE !== "dev", {
    message: "AUTH_MODE=dev is refused when NODE_ENV=production",
    path: ["AUTH_MODE"],
  });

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
