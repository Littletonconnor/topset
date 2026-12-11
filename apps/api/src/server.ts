// Wires the layers into one app. The only file that sees both http/ and mcp/.
import type { Env } from "./config/env.ts";
import { openDatabase } from "./db/client.ts";
import { createHttpApp } from "./http/app.ts";
import type { Logger } from "./log.ts";
import { mcpHandler } from "./mcp/server.ts";

export function createServer(env: Pick<Env, "DATABASE_URL" | "DATABASE_POOL_MAX" | "AUTH_MODE">, logger: Logger) {
  const database = openDatabase({ url: env.DATABASE_URL, poolMax: env.DATABASE_POOL_MAX });
  const deps = { db: database.db, now: () => new Date() };
  const app = createHttpApp({
    deps,
    authMode: env.AUTH_MODE,
    logger,
    mcp: mcpHandler(deps, { devSignIn: env.AUTH_MODE === "dev" }),
  });
  return { app, deps, close: database.close };
}
