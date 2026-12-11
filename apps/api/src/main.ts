// Starts the API and MCP server: parse the environment, open the pool, listen.
import { serve } from "@hono/node-server";
import { parseEnv } from "./config/env.ts";
import { createLogger } from "./log.ts";
import { createServer } from "./server.ts";

const env = parseEnv(process.env);
const logger = createLogger({ write: (line) => process.stdout.write(line), file: env.LOG_FILE });
const server = createServer(env, logger);

const http = serve({ fetch: server.app.fetch, port: env.PORT }, (info) => {
  logger.log("info", "listening", { port: info.port, auth: env.AUTH_MODE, env: env.NODE_ENV });
});

function shutdown(signal: string) {
  logger.log("info", "stopping", { signal });
  http.close();
  server.close().then(
    () => process.exit(0),
    (err: unknown) => {
      logger.log("error", "close failed", { err });
      process.exit(1);
    },
  );
}

process.on("SIGTERM", shutdown);
process.on("SIGINT", shutdown);
