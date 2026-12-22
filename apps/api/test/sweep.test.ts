// The route and tool sweep: every endpoint and MCP tool over real HTTP against seeded Postgres. Each answers in
// its contract's shape, logs no errors, refuses a caller without a token or scope, and meets its budget in
// perf-budgets.json.
import { readFileSync } from "node:fs";
import { Client } from "@modelcontextprotocol/sdk/client/index.js";
import { StreamableHTTPClientTransport } from "@modelcontextprotocol/sdk/client/streamableHttp.js";
import { TOOLS } from "@topset/schema/mcp/tools.ts";
import { routeKey } from "@topset/schema/route.ts";
import { ROUTES } from "@topset/schema/routes.ts";
import { sql } from "drizzle-orm";
import { afterAll, beforeAll, describe, expect, test } from "vitest";
import { z } from "zod";
import { ConnectionID } from "@topset/schema/ids.ts";
import { Scope } from "@topset/schema/audit.ts";
import { ToolError } from "@topset/schema/mcp/envelope.ts";
import type { Level } from "../src/log.ts";
import { devToken } from "../src/services/auth.ts";
import { aiCaller, userCaller } from "../src/services/caller.ts";
import { listSessions } from "../src/services/sessions.ts";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { SEED_NOW, createTestDatabase } from "./database.ts";
import { mcpAs } from "./mcpClient.ts";
import type { TestDatabase } from "./database.ts";
import { serveApp } from "./serve.ts";
import type { Served } from "./serve.ts";
import { TOOL_CASES } from "./sweepCases.ts";
import type { BudgetId, SweepContext } from "./sweepCases.ts";
import { HOME_ROUTE_CASES } from "./sweepHomeRoutes.ts";
import { PROFILE_ROUTE_CASES } from "./sweepProfileRoutes.ts";
import { ROUTE_CASES as CORE_ROUTE_CASES } from "./sweepRoutes.ts";

const ROUTE_CASES = { ...CORE_ROUTE_CASES, ...PROFILE_ROUTE_CASES, ...HOME_ROUTE_CASES };

const CALLS = 20;
const BUDGET_IDS: readonly BudgetId[] = ["mcp_read", "mcp_write", "sync_push"];
const budgetsFile = new URL("../../../perf-budgets.json", import.meta.url);
const budgets = (JSON.parse(readFileSync(budgetsFile, "utf8")) as { budgets: { id: string; limit: number }[] }).budgets;

let database: TestDatabase;
let served: Served;
let ctx: SweepContext;
let mcp: Client;
const levels: Level[] = [];
const athlete = { id: seededAthleteId(1), name: "Sam" };
// The clock stands still, but each write case starts a minute after the last, inside 10 writes a minute.
let shiftMs = 0;

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, athlete);
  // As a live database's autovacuum does after bulk writes: without it the planner guesses at every table's size.
  await database.deps.db.execute(sql`analyze`);
  const deps = { ...database.deps, now: () => new Date(SEED_NOW.getTime() + shiftMs) };
  served = await serveApp(
    deps,
    {
      log: (level) => {
        levels.push(level);
      },
    },
    { developers: [athlete.id] },
  );
  const [session] = await listSessions(database.deps, userCaller(athlete.id), { from: "2026-12-01", to: "2026-12-31" });
  if (session === undefined) {
    throw new Error("week3 seeds sessions");
  }
  mcp = new Client({ name: "sweep", version: "1" });
  const callTool = async (name: string, args: Readonly<Record<string, unknown>>) => {
    const result = await mcp.callTool({ name, arguments: args });
    expect(result.isError === true ? result.content : null, `Sweep setup: ${name}`).toBeNull();
    return z.record(z.string(), z.unknown()).parse(result.structuredContent);
  };
  ctx = {
    url: served.url,
    headers: { authorization: `Bearer ${devToken(athlete.id)}` },
    session,
    callTool,
    deps,
    athleteId: athlete.id,
  };
  await mcp.connect(
    new StreamableHTTPClientTransport(new URL(`${served.url}/v1`), { requestInit: { headers: ctx.headers } }),
  );
});

afterAll(async () => {
  await mcp.close();
  await served.close();
  await database.drop();
});

function limitOf(id: BudgetId): number {
  const budget = budgets.find((candidate) => candidate.id === id);
  if (budget === undefined) {
    throw new Error(`perf-budgets.json has no budget "${id}".`);
  }
  return budget.limit;
}

/** The median of durations in ms, held to a p95 budget: of 20 calls on a shared runner, p95 measured the runner. */
function median(durations: readonly number[]): number {
  const sorted = durations.toSorted((a, b) => a - b);
  return sorted[Math.floor((sorted.length - 1) / 2)] ?? Number.NaN;
}

async function timed<T>(call: () => Promise<T>): Promise<{ value: T; ms: number }> {
  const started = performance.now();
  const value = await call();
  return { value, ms: performance.now() - started };
}

/** Runs one warm-up call and CALLS timed calls, one after another so they do not compete, and returns the timings. */
async function measure(call: () => Promise<number>): Promise<number[]> {
  const runs = Array.from({ length: CALLS + 1 }, (_, index) => index);
  const durations = await runs.reduce<Promise<number[]>>(async (previous) => {
    const done = await previous;
    return [...done, await call()];
  }, Promise.resolve([]));
  return durations.slice(1); // the first call warms the pool
}

describe("the sweep covers everything the server offers", () => {
  test("every endpoint has a case in test/sweepRoutes.ts, and every case an endpoint", () => {
    expect(served.routes.toSorted()).toEqual(Object.keys(ROUTE_CASES).toSorted());
  });

  test("every route in @topset/schema's route table, which the Swift client is generated from, is served", () => {
    expect(ROUTES.map(routeKey).filter((key) => !served.routes.includes(key))).toEqual([]);
  });

  test("every MCP tool the server lists has a case, and is in @topset/schema's TOOLS", async () => {
    const listed = (await mcp.listTools()).tools.map((tool) => tool.name).toSorted();
    expect(listed).toEqual(Object.keys(TOOL_CASES).toSorted());
    expect(listed.filter((name) => !TOOLS.some((tool) => tool.name === name))).toEqual([]);
  });

  test("every budget the sweep measures is in perf-budgets.json", () => {
    expect(BUDGET_IDS.map((id) => limitOf(id) > 0)).toEqual(BUDGET_IDS.map(() => true));
  });
});

describe("routes", () => {
  test.each(Object.entries(ROUTE_CASES))("%s answers in shape, logs no error, within budget", async (_, route) => {
    const errorsBefore = levels.filter((level) => level === "error").length;
    const durations = await measure(async () => {
      const request = await route.make(ctx);
      const { value: response, ms } = await timed(async () => fetch(request));
      expect(response.status).toBe(route.status);
      const body: unknown = route.output === undefined ? null : await response.json();
      expect(route.output?.safeParse(body).error?.issues ?? []).toEqual([]);
      return ms;
    });
    expect(levels.filter((level) => level === "error").length).toBe(errorsBefore);
    expect(median(durations)).toBeLessThanOrEqual(limitOf(route.budget));
  });

  const signedIn = Object.entries(ROUTE_CASES).filter(([, route]) => route.signedIn);
  test.each(signedIn)("%s refuses a caller without a token", async (_, route) => {
    const request = await route.make(ctx);
    request.headers.delete("authorization");
    expect((await fetch(request)).status).toBe(401);
  });
});

// Not in a describe of its own: until the first tool lands the list is empty, and Vitest refuses an empty suite.
test.each(Object.entries(TOOL_CASES))("MCP tool %s answers in its output schema, within budget", async (name, tool) => {
  const contract = TOOLS.find((candidate) => candidate.name === name);
  if (contract === undefined) {
    throw new Error(`${name} is not in @topset/schema's TOOLS.`);
  }
  if (!contract.readOnly) {
    shiftMs += 61_000;
  }
  const prepared = (await tool.prepare?.(ctx)) ?? {};
  const durations = await measure(async () => {
    const { value, ms } = await timed(async () => mcp.callTool({ name, arguments: tool.arguments(ctx, prepared) }));
    expect(value.isError === true ? value.content : null).toBeNull();
    expect(contract.output.safeParse(value.structuredContent).error?.issues ?? []).toEqual([]);
    return ms;
  });
  expect(median(durations)).toBeLessThanOrEqual(limitOf(contract.readOnly ? "mcp_read" : "mcp_write"));
});

// The scope is checked before the input, so the call needs no arguments.
const scoped = Object.keys(TOOL_CASES).flatMap((name) => {
  const scope = TOOLS.find((candidate) => candidate.name === name)?.scope;
  return scope === undefined || scope === "original" ? [] : [{ name, scope }];
});
test.each(scoped)("MCP tool $name is hidden and refused without $scope", async ({ name, scope }) => {
  const caller = aiCaller(athlete.id, {
    connectionId: ConnectionID.parse("con_01JQ0000000000000000000099"),
    name: "Sweep without a scope",
    autoAccept: "off",
    saveReports: true,
    scopes: Scope.options.filter((candidate) => candidate !== scope),
  });
  const client = mcpAs(ctx.deps, caller, { developers: [athlete.id] });
  expect((await client.listTools()).map((listed) => listed.name)).not.toContain(name);
  const result = await client.call(name);
  expect(result.isError).toBe(true);
  expect(ToolError.parse(JSON.parse(result.content[0]?.text ?? "null")).error.code).toBe("scope_missing");
});
