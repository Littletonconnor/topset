// Serves the whole app on a free port, so tests call it over real HTTP.
import type { AddressInfo } from "node:net";
import { serve } from "@hono/node-server";
import { createHttpApp } from "../src/http/app.ts";
import { silentLogger } from "../src/log.ts";
import type { Logger } from "../src/log.ts";
import { mcpHandler } from "../src/mcp/server.ts";
import { ROOMY_READS } from "./mcpClient.ts";
import type { Deps } from "../src/services/caller.ts";

export interface Served {
  readonly url: string;
  /** Every endpoint the app serves, as "METHOD /path"; middleware is left out. */
  readonly routes: readonly string[];
  readonly close: () => Promise<void>;
}

export async function serveApp(
  deps: Deps,
  logger: Logger = silentLogger,
  options: { readonly readsPerMinute?: number } = {},
): Promise<Served> {
  const app = createHttpApp({
    deps,
    authMode: "dev",
    logger,
    mcp: mcpHandler(deps, { devSignIn: true, readsPerMinute: options.readsPerMinute ?? ROOMY_READS }),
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
