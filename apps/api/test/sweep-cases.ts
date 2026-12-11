// What the route and tool sweep calls (RFC 0006, part 3). Every endpoint the
// app serves and every tool the MCP server lists needs an entry here, or the
// sweep fails naming it. A case builds one request; work it needs first, such
// as storing a session to delete, happens in `make` and is not timed.
import { Athlete } from "@topset/schema/athlete.ts";
import { SessionExerciseID, SessionID, SetID } from "@topset/schema/ids.ts";
import { Session } from "@topset/schema/log.ts";
import { z } from "zod";
import { newId } from "../src/services/ids.ts";

/** Ids in perf-budgets.json. */
export type BudgetId = "mcp_read" | "mcp_write" | "sync_push";

export interface SweepContext {
  readonly url: string;
  readonly headers: Readonly<Record<string, string>>;
  /** A session the seeded athlete owns, with every set. */
  readonly session: Session;
}

export interface RouteCase {
  readonly budget: BudgetId;
  readonly status: number;
  /** Parses the response body; omitted for an empty reply. */
  readonly output?: z.ZodType;
  /** Whether a call without a token must be refused. */
  readonly signedIn: boolean;
  readonly make: (ctx: SweepContext) => Promise<Request>;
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
  if (stored.status !== 204) throw new Error(`Storing a session for the sweep answered ${stored.status}.`);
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
    make: async (ctx) => new Request(`${ctx.url}/healthz`),
  },
  "ALL /v1": {
    budget: "mcp_read",
    status: 200,
    output: z.object({ result: z.object({ serverInfo: z.object({ name: z.literal("topset") }) }) }),
    signedIn: true,
    make: async (ctx) =>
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
    make: async (ctx) => new Request(`${ctx.url}/v1/me`, { headers: ctx.headers }),
  },
  "GET /v1/sessions": {
    budget: "mcp_read",
    status: 200,
    output: z.object({ sessions: z.array(Session).min(1) }),
    signedIn: true,
    make: async (ctx) => new Request(`${ctx.url}/v1/sessions?from=2026-12-01&to=2026-12-31`, { headers: ctx.headers }),
  },
  "GET /v1/sessions/:id": {
    budget: "mcp_read",
    status: 200,
    output: Session,
    signedIn: true,
    make: async (ctx) => new Request(`${ctx.url}/v1/sessions/${ctx.session.id}`, { headers: ctx.headers }),
  },
  "PUT /v1/sessions/:id": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    make: async (ctx) => {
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
};

export interface ToolCase {
  /** The tool's arguments; the output is parsed with the tool's schema in @topset/schema. */
  readonly arguments: (ctx: SweepContext) => Readonly<Record<string, unknown>>;
}

/** One entry per MCP tool, added with the tool. */
export const TOOL_CASES: Readonly<Record<string, ToolCase>> = {
  // pnpm new:tool adds a case above this line.
};
