// The route sweep's cases for what the app keeps for a lifter, and the body
// metrics a new phone reads back. Part of ROUTE_CASES in sweepRoutes.ts.
import { Kept, KeptFile, MetricList } from "@topset/schema/kept.ts";
import { SessionChanges } from "@topset/schema/sessionChanges.ts";
import type { SweepContext } from "./sweepCases.ts";
import type { RouteCase } from "./sweepRoutes.ts";

const ROUTE_FILE = {
  key: "route/ses_01JQ0000000000000000000001/run",
  bytes_base64: Buffer.from("4076640 -7397430\n4076650 -7397440").toString("base64"),
};

const put = (ctx: SweepContext, path: string, body: unknown): Request =>
  new Request(`${ctx.url}${path}`, {
    method: "PUT",
    headers: { ...ctx.headers, "content-type": "application/json" },
    body: JSON.stringify(body),
  });

export const KEPT_ROUTE_CASES: Readonly<Record<string, RouteCase>> = {
  "GET /v1/sessions/changes": {
    budget: "mcp_read",
    status: 200,
    output: SessionChanges,
    signedIn: true,
    make: (ctx) => new Request(`${ctx.url}/v1/sessions/changes`, { headers: ctx.headers }),
  },
  "GET /v1/kept": {
    budget: "mcp_read",
    status: 200,
    output: Kept,
    signedIn: true,
    make: (ctx) => new Request(`${ctx.url}/v1/kept`, { headers: ctx.headers }),
  },
  "PUT /v1/kept": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    make: (ctx) => put(ctx, "/v1/kept", { items: [{ key: "weight.goal", value: "e30=" }] }),
  },
  "GET /v1/kept/file": {
    budget: "mcp_read",
    status: 200,
    output: KeptFile,
    signedIn: true,
    make: async (ctx) => {
      await fetch(put(ctx, "/v1/kept/file", ROUTE_FILE));
      return new Request(`${ctx.url}/v1/kept/file?key=${encodeURIComponent(ROUTE_FILE.key)}`, { headers: ctx.headers });
    },
  },
  "PUT /v1/kept/file": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    make: (ctx) => put(ctx, "/v1/kept/file", ROUTE_FILE),
  },
  "GET /v1/metrics": {
    budget: "mcp_read",
    status: 200,
    output: MetricList,
    signedIn: true,
    make: (ctx) => new Request(`${ctx.url}/v1/metrics`, { headers: ctx.headers }),
  },
};
