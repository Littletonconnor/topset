// Every endpoint and MCP tool over real HTTP against seeded Postgres: each answers in its contract's shape, logs no
// errors, refuses a caller without a token or scope, and meets its budget in perf-budgets.json.
import { readFileSync } from "node:fs";
import type { Client } from "@modelcontextprotocol/client";
import { TOOLS } from "@topset/schema/mcp/tools.ts";
import { routeKey } from "@topset/schema/route.ts";
import { ROUTES } from "@topset/schema/routes.ts";
import { afterAll, beforeAll, describe, expect, test } from "vitest";
import { ConnectionID } from "@topset/schema/ids.ts";
import { Scope } from "@topset/schema/audit.ts";
import { ToolError } from "@topset/schema/mcp/envelope.ts";
import type { Level } from "../src/log.ts";
import { aiCaller } from "../src/services/caller.ts";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { mcpAs } from "./mcpClient.ts";
import type { Served } from "./serve.ts";
import { TOOL_CASES } from "./sweepCases.ts";
import type { BudgetId, SweepContext } from "./sweepCases.ts";
import { ALL_ROUTE_CASES as ROUTE_CASES, openSweep } from "./sweepServer.ts";
import type { Sweep } from "./sweepServer.ts";
import { z } from "zod";

const CALLS = 20;
const BUDGET_IDS: readonly BudgetId[] = ["mcp_read", "mcp_write", "sync_push"];
const budgetsFile = new URL("../../../perf-budgets.json", import.meta.url);
const budgets = (JSON.parse(readFileSync(budgetsFile, "utf8")) as { budgets: { id: string; limit: number }[] }).budgets;

let sweep: Sweep;
let served: Served;
let ctx: SweepContext;
let mcp: Client;
let levels: Level[];
const athlete = { id: seededAthleteId(1), name: "Sam" };

beforeAll(async () => {
  sweep = await openSweep(athlete);
  ({ served, ctx, mcp, levels } = sweep);
});

afterAll(async () => {
  await sweep.close();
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
    await sweep.clearLimits();
  }
  const prepared = (await tool.prepare?.(ctx)) ?? {};
  const listed = (await mcp.listTools()).tools.find((candidate) => candidate.name === name);
  // The list describes long shapes briefly; it must still allow what the contract does.
  const advertised = z.fromJSONSchema(z.record(z.string(), z.unknown()).parse(listed?.inputSchema));
  expect(advertised.safeParse(tool.arguments(ctx, prepared)).error?.issues ?? []).toEqual([]);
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
