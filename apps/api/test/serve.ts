// Serves the whole app on a free port, so tests call it over real HTTP (RFC 0005).
import type { AddressInfo } from "node:net";
import { serve } from "@hono/node-server";
import { createHttpApp } from "../src/http/app.ts";
import { silentLogger } from "../src/log.ts";
import { mcpHandler } from "../src/mcp/server.ts";
import type { Deps } from "../src/services/caller.ts";

export interface Served {
  readonly url: string;
  readonly close: () => Promise<void>;
}

export async function serveApp(deps: Deps): Promise<Served> {
  const app = createHttpApp({
    deps,
    authMode: "dev",
    logger: silentLogger,
    mcp: mcpHandler(deps, { devSignIn: true }),
  });
  return new Promise((resolve) => {
    const server = serve({ fetch: app.fetch, port: 0, hostname: "127.0.0.1" }, (info: AddressInfo) => {
      resolve({
        url: `http://127.0.0.1:${info.port}`,
        close: async () =>
          new Promise<void>((done) => {
            server.close(() => done());
          }),
      });
    });
  });
}
