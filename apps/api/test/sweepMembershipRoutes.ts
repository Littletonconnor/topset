// The route sweep's cases for the free week and paying. Part of ROUTE_CASES
// in sweepServer.ts.
import { Membership } from "@topset/schema/membership.ts";
import { notification, renewal, transaction } from "./appleSigned.ts";
import type { SweepContext } from "./sweepCases.ts";
import type { RouteCase } from "./sweepRoutes.ts";

const WEEK = { signed: new Date("2026-12-01T12:00:00Z"), expires: new Date("2026-12-08T12:00:00Z") };

const send = (ctx: SweepContext, route: { method: string; path: string }, body: unknown): Request =>
  new Request(`${ctx.url}${route.path}`, {
    method: route.method,
    headers: { ...ctx.headers, "content-type": "application/json" },
    body: JSON.stringify(body),
  });

export const MEMBERSHIP_ROUTE_CASES: Readonly<Record<string, RouteCase>> = {
  "GET /v1/membership": {
    budget: "mcp_read",
    status: 200,
    output: Membership,
    signedIn: true,
    make: (ctx) => new Request(`${ctx.url}/v1/membership`, { headers: ctx.headers }),
  },
  "PUT /v1/membership": {
    budget: "sync_push",
    status: 200,
    output: Membership,
    signedIn: true,
    make: (ctx) =>
      send(
        ctx,
        { method: "PUT", path: "/v1/membership" },
        { transaction: transaction(WEEK), renewal: renewal(WEEK.signed) },
      ),
  },
  "POST /apple/notifications": {
    budget: "sync_push",
    status: 200,
    signedIn: false,
    make: (ctx) =>
      send(
        ctx,
        { method: "POST", path: "/apple/notifications" },
        {
          signedPayload: notification("DID_RENEW", { signedTransactionInfo: transaction(WEEK) }),
        },
      ),
  },
};
