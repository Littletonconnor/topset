// Starts the API and MCP server: parse the environment, start crash reporting,
// open the pool and fetch the sign-in keys, then listen.
import { serve } from "@hono/node-server";
import { readEnv } from "./config/env.ts";
import { startCrashReporting } from "./crashReporting.ts";
import { finishRequests } from "./finishRequests.ts";
import { createLogger } from "./log.ts";
import { startPulse } from "./processPulse.ts";
import { createServer } from "./server.ts";

const env = readEnv();
const reporting = startCrashReporting({
  dsn: env.SENTRY_DSN,
  environment: env.RAILWAY_ENVIRONMENT_NAME ?? env.NODE_ENV,
  release: env.RAILWAY_GIT_COMMIT_SHA,
});
const logger = createLogger({
  write: (line) => {
    process.stdout.write(line);
  },
  file: env.LOG_FILE,
  forward: reporting?.forward,
});
const server = createServer(env, logger);
const stopPulse = startPulse(logger);

// Railway sends requests here only once this listens, so nobody waits for the warm-up.
await server.warmUp();
const stopKeeping = server.stayWarm();

const http = serve({ fetch: server.app.fetch, port: env.PORT }, (info) => {
  logger.log("info", "listening", {
    port: info.port,
    auth: env.AUTH_MODE,
    env: env.NODE_ENV,
    crash_reporting: reporting !== null,
  });
});

/** Longer than any request takes, and inside the 20 seconds Railway waits (.railway/railway.ts). */
const FINISH_MS = 10_000;

/** Answers what is already here, closes the pool, sends what crash reporting still holds, and exits. */
async function shutdown(signal: string) {
  logger.log("info", "stopping", { signal });
  stopPulse();
  stopKeeping();
  const finished = await finishRequests(http, FINISH_MS);
  if (!finished) {
    logger.log("warn", "requests cut off", { waited_ms: FINISH_MS });
  }
  let code = 0;
  try {
    await server.close();
  } catch (error) {
    logger.log("error", "close failed", { err: error });
    code = 1;
  }
  await reporting?.close(2000);
  process.exit(code);
}

function onSignal(signal: string) {
  shutdown(signal).catch((error: unknown) => {
    logger.log("error", "shutdown failed", { err: error });
    process.exit(1);
  });
}

process.on("SIGTERM", onSignal);
process.on("SIGINT", onSignal);
