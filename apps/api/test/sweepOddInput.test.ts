// Every endpoint and MCP tool, sent what the app's own tests never send: a lifter the server doesn't know yet, and
// each field in turn holding something strange. A refusal is fine. A 500 is a bug, and a workout that can't be saved.
import type { Client } from "@modelcontextprotocol/sdk/client/index.js";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import type { Level } from "../src/log.ts";
import { devToken } from "../src/services/auth.ts";
import { afterAll, beforeAll, describe, expect, test } from "vitest";
import { oddVersions } from "./oddVersions.ts";
import type { OddVersion } from "./oddVersions.ts";
import { TOOL_CASES } from "./sweepCases.ts";
import type { SweepContext } from "./sweepCases.ts";
import { ALL_ROUTE_CASES, openSweep } from "./sweepServer.ts";
import type { Sweep } from "./sweepServer.ts";

let sweep: Sweep;
let ctx: SweepContext;
let mcp: Client;
let levels: Level[];

beforeAll(async () => {
  sweep = await openSweep({ id: seededAthleteId(1), name: "Sam" });
  ({ ctx, mcp, levels } = sweep);
});

afterAll(async () => {
  await sweep.close();
});

const errors = (): number => levels.filter((level) => level === "error").length;

/** Sends each version in turn and names those the server logged an error for, which is every 500. */
async function breaking(versions: readonly OddVersion[], send: (body: string) => Promise<void>): Promise<string[]> {
  const broke: string[] = [];
  await versions.reduce(async (previous, { what, body }) => {
    await previous;
    const before = errors();
    await send(body);
    if (errors() > before) {
      broke.push(what);
    }
  }, Promise.resolve());
  return broke;
}

const signedIn = Object.entries(ALL_ROUTE_CASES).filter(([, route]) => route.signedIn);

describe("a lifter who just signed in, before the phone has sent a profile", () => {
  test.each(signedIn)("%s answers without a server error", async (_, route) => {
    const before = errors();
    const request = await route.make(ctx);
    request.headers.set("authorization", `Bearer ${devToken(seededAthleteId(77))}`);
    const response = await fetch(request);
    expect(response.status, await response.text()).toBeLessThan(500);
    expect(errors()).toBe(before);
  });
});

// In the order written: each posts to the one lifter, and Progress is full after three findings.
describe("one strange field at a time", { shuffle: false }, () => {
  const written = signedIn.filter(([key]) => /^(?:PUT|POST) /.test(key));
  test.each(written)("%s never answers with a server error", async (_, route) => {
    const request = await route.make(ctx);
    const text = await request.clone().text();
    if (request.headers.get("content-type")?.includes("json") !== true || text === "") {
      return;
    }
    const broke = await breaking(oddVersions(JSON.parse(text)), async (body) => {
      await (await fetch(request.url, { method: request.method, headers: request.headers, body })).text();
    });
    expect(broke).toEqual([]);
  });

  test.each(Object.entries(TOOL_CASES))("MCP tool %s never fails with a server error", async (name, tool) => {
    await sweep.clearHome();
    await sweep.clearLimits();
    const prepared = (await tool.prepare?.(ctx)) ?? {};
    const broke = await breaking(oddVersions(tool.arguments(ctx, prepared)), async (body) => {
      await sweep.clearLimits();
      await mcp.callTool({ name, arguments: JSON.parse(body) as Record<string, unknown> });
    });
    expect(broke).toEqual([]);
  });
});
