// What the route sweep calls. Every endpoint the app serves needs an entry
// here, or the sweep fails naming it. A case builds one request; work it needs
// first, such as storing a session to delete, happens in `make` and is not timed.
import { Athlete } from "@topset/schema/athlete.ts";
import { Proposal } from "@topset/schema/audit.ts";
import { SessionExerciseID, SessionID, SetID } from "@topset/schema/ids.ts";
import { Session } from "@topset/schema/log.ts";
import { UndoResult } from "@topset/schema/syncRoutes.ts";
import { FeatureList } from "@topset/schema/features.ts";
import { z } from "zod";
import { newId } from "../src/services/ids.ts";
import type { BudgetId, SweepContext } from "./sweepCases.ts";
import { CHALLENGE_ROUTE_CASES } from "./sweepChallengeRoutes.ts";
import { RAN_WITH_ROUTE_CASES } from "./sweepRanWithRoutes.ts";
import { FRIEND_BOARD_ROUTE_CASES } from "./sweepFriendBoardRoutes.ts";
import { SHARED_LINK_ROUTE_CASES } from "./sweepSharedLinkRoutes.ts";
import { FRIEND_PHOTO_ROUTE_CASES } from "./sweepFriendPhotoRoutes.ts";
import { FRIEND_PROGRAM_ROUTE_CASES } from "./sweepFriendProgramRoutes.ts";
import { FRIEND_REQUEST_ROUTE_CASES } from "./sweepFriendRequestRoutes.ts";
import { FRIEND_ROUTE_CASES } from "./sweepFriendRoutes.ts";
import { PAGE_ROUTE_CASES } from "./sweepPageRoutes.ts";
import { PROGRAM_ROUTE_CASES } from "./sweepProgramRoutes.ts";
import { aiNoteChange, pendingAdjustment } from "./sweepSetup.ts";

export interface RouteCase {
  readonly budget: BudgetId;
  readonly status: number;
  /** Parses the response body; omitted for an empty reply. */
  readonly output?: z.ZodType;
  /** Whether a call without a token must be refused. */
  readonly signedIn: boolean;
  readonly make: (ctx: SweepContext) => Request | Promise<Request>;
}

const json = (ctx: SweepContext) => ({ ...ctx.headers, "content-type": "application/json" });

/** The seeded session under new ids, its exercises and sets included, since child ids are unique too. */
async function storeCopy(ctx: SweepContext): Promise<Session> {
  const exercises = ctx.session.exercises.map((exercise) => ({
    ...exercise,
    id: newId("sex", SessionExerciseID),
    sets: exercise.sets.map((set) => ({ ...set, id: newId("set", SetID) })),
  }));
  const copy = { ...ctx.session, id: newId("ses", SessionID), exercises };
  const stored = await fetch(`${ctx.url}/v1/sessions/${copy.id}`, {
    method: "PUT",
    headers: json(ctx),
    body: JSON.stringify(copy),
  });
  if (stored.status !== 204) {
    throw new Error(`Storing a session for the sweep answered ${stored.status}.`);
  }
  return copy;
}

export const MCP_INITIALIZE = {
  jsonrpc: "2.0",
  id: 1,
  method: "initialize",
  params: { protocolVersion: "2025-11-25", capabilities: {}, clientInfo: { name: "sweep", version: "1" } },
};

export const ROUTE_CASES: Readonly<Record<string, RouteCase>> = {
  "GET /healthz": {
    budget: "mcp_read",
    status: 200,
    output: z.object({ ok: z.literal(true) }),
    signedIn: false,
    make: (ctx) => new Request(`${ctx.url}/healthz`),
  },
  "GET /features": {
    budget: "mcp_read",
    status: 200,
    output: FeatureList,
    signedIn: false,
    make: (ctx) => new Request(`${ctx.url}/features`),
  },
  "GET /.well-known/apple-app-site-association": {
    budget: "mcp_read",
    status: 200,
    output: z.object({ applinks: z.object({ details: z.array(z.object({ appIDs: z.array(z.string()) })) }) }),
    signedIn: false,
    make: (ctx) => new Request(`${ctx.url}/.well-known/apple-app-site-association`),
  },
  "GET /open/:kind/:id": {
    budget: "mcp_read",
    status: 200,
    signedIn: false,
    make: (ctx) => new Request(`${ctx.url}/open/reports/rpt_01JEBA7K3M9Q2X5V8C4N6R1T0H`),
  },
  "ALL /v1": {
    budget: "mcp_read",
    status: 200,
    output: z.object({ result: z.object({ serverInfo: z.object({ name: z.literal("topset") }) }) }),
    signedIn: true,
    make: (ctx) =>
      new Request(`${ctx.url}/v1`, {
        method: "POST",
        headers: { ...json(ctx), accept: "application/json, text/event-stream" },
        body: JSON.stringify(MCP_INITIALIZE),
      }),
  },
  "GET /v1/me": {
    budget: "mcp_read",
    status: 200,
    output: Athlete,
    signedIn: true,
    make: (ctx) => new Request(`${ctx.url}/v1/me`, { headers: ctx.headers }),
  },
  "GET /v1/sessions": {
    budget: "mcp_read",
    status: 200,
    output: z.object({ sessions: z.array(Session).min(1) }),
    signedIn: true,
    make: (ctx) => new Request(`${ctx.url}/v1/sessions?from=2026-12-01&to=2026-12-31`, { headers: ctx.headers }),
  },
  "GET /v1/sessions/:id": {
    budget: "mcp_read",
    status: 200,
    output: Session,
    signedIn: true,
    make: (ctx) => new Request(`${ctx.url}/v1/sessions/${ctx.session.id}`, { headers: ctx.headers }),
  },
  "PUT /v1/sessions/:id": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    make: (ctx) => {
      const body = JSON.stringify({ ...ctx.session, note: "Swept." });
      return new Request(`${ctx.url}/v1/sessions/${ctx.session.id}`, { method: "PUT", headers: json(ctx), body });
    },
  },
  "DELETE /v1/sessions/:id": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    make: async (ctx) => {
      const copy = await storeCopy(ctx);
      return new Request(`${ctx.url}/v1/sessions/${copy.id}`, { method: "DELETE", headers: ctx.headers });
    },
  },
  "POST /v1/metrics": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    make: (ctx) => {
      const day = { measured_at: "2026-12-08T07:00:00Z", local_date: "2026-12-08" };
      const metrics = [
        { type: "hrv_ms", value: 52, external_id: "hrv_ms:2026-12-08", ...day },
        { type: "sleep_min", value: 431, external_id: "sleep_min:2026-12-08", ...day },
        { type: "bodyweight_lb", value: 184.6, external_id: "bodyweight_lb:2026-12-08", ...day },
      ];
      const body = JSON.stringify({ provider: "apple_health", metrics });
      return new Request(`${ctx.url}/v1/metrics`, { method: "POST", headers: json(ctx), body });
    },
  },
  "GET /v1/proposals": {
    budget: "mcp_read",
    status: 200,
    output: z.object({ proposals: z.array(Proposal) }),
    signedIn: true,
    make: (ctx) => new Request(`${ctx.url}/v1/proposals?status=all`, { headers: ctx.headers }),
  },
  "POST /v1/proposals/:id/accept": {
    budget: "mcp_write",
    status: 200,
    output: Proposal,
    signedIn: true,
    make: async (ctx) => {
      const id = await pendingAdjustment(ctx);
      return new Request(`${ctx.url}/v1/proposals/${id}/accept`, { method: "POST", headers: ctx.headers });
    },
  },
  "POST /v1/proposals/:id/reject": {
    budget: "mcp_write",
    status: 200,
    output: Proposal,
    signedIn: true,
    make: async (ctx) => {
      const id = await pendingAdjustment(ctx);
      const body = JSON.stringify({ note: "Feeling fine today" });
      return new Request(`${ctx.url}/v1/proposals/${id}/reject`, { method: "POST", headers: json(ctx), body });
    },
  },
  "POST /v1/changes/:id/undo": {
    budget: "mcp_write",
    status: 200,
    output: UndoResult,
    signedIn: true,
    make: async (ctx) => {
      const id = await aiNoteChange(ctx);
      return new Request(`${ctx.url}/v1/changes/${id}/undo`, { method: "POST", headers: ctx.headers });
    },
  },
  ...PROGRAM_ROUTE_CASES,
  ...PAGE_ROUTE_CASES,
  ...FRIEND_ROUTE_CASES,
  ...FRIEND_PROGRAM_ROUTE_CASES,
  ...FRIEND_PHOTO_ROUTE_CASES,
  ...FRIEND_REQUEST_ROUTE_CASES,
  ...SHARED_LINK_ROUTE_CASES,
  ...FRIEND_BOARD_ROUTE_CASES,
  ...CHALLENGE_ROUTE_CASES,
  ...RAN_WITH_ROUTE_CASES,
};
