// The two generations of MCP at one address: from 2026-07-28 each request
// carries its own version, before it a client says hello first. An AI on
// either gets the same tools, prompts and answers, over real HTTP.
import { Client, StreamableHTTPClientTransport } from "@modelcontextprotocol/client";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { devToken } from "../src/services/auth.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { serveApp } from "./serve.ts";
import type { Served } from "./serve.ts";

const CURRENT = "2026-07-28";
const athlete = { id: seededAthleteId(1), name: "Sam" };
const authorization = `Bearer ${devToken(athlete.id)}`;
let database: TestDatabase;
let served: Served;

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, athlete);
  served = await serveApp(database.deps);
});

afterAll(async () => {
  await served.close();
  await database.drop();
});

async function connect(mode: "auto" | "legacy"): Promise<Client> {
  const client = new Client({ name: "versions", version: "1" }, { versionNegotiation: { mode } });
  const requestInit = { headers: { authorization } };
  await client.connect(new StreamableHTTPClientTransport(new URL(`${served.url}/v1`), { requestInit }));
  return client;
}

/** One message in the current version, as an AI writes it by hand. */
async function send(method: string, params: Record<string, unknown> = {}): Promise<Record<string, unknown>> {
  const envelope = {
    "io.modelcontextprotocol/protocolVersion": CURRENT,
    "io.modelcontextprotocol/clientCapabilities": {},
  };
  const headers = {
    authorization,
    accept: "application/json, text/event-stream",
    "content-type": "application/json",
    "mcp-method": method,
    "mcp-protocol-version": CURRENT,
    ...(typeof params.name === "string" ? { "mcp-name": params.name } : {}),
  };
  const body = JSON.stringify({ jsonrpc: "2.0", id: 1, method, params: { ...params, _meta: envelope } });
  const response = await fetch(`${served.url}/v1`, { method: "POST", headers, body });
  expect(response.headers.get("content-type")).toContain("application/json");
  return (await response.json()) as Record<string, unknown>;
}

describe("one address, both generations", () => {
  it.each([
    ["auto", CURRENT],
    ["legacy", "2025-11-25"],
  ] as const)(
    "a client that starts %s speaks %s and gets the rules, the lists and an answer",
    async (mode, version) => {
      const client = await connect(mode);
      expect(client.getNegotiatedProtocolVersion()).toBe(version);
      expect(client.getInstructions()).toContain("load × reps @ RPE");
      expect((await client.listTools()).tools.map((tool) => tool.name)).toContain("propose_program");
      expect((await client.listPrompts()).prompts.map((prompt) => prompt.name)).toContain("build_program");
      expect((await client.listResources()).resources.map((resource) => resource.uri)).toContain("topset://glossary");
      const answer = await client.callTool({ name: "get_athlete", arguments: {} });
      expect(answer.structuredContent).toMatchObject({ athlete: { units: "lb" } });
      await client.close();
    },
  );

  it("never offers to announce changes, as nothing stays open to announce them", async () => {
    const quiet = { listChanged: false };
    const clients = await Promise.all([connect("auto"), connect("legacy")]);
    for (const client of clients) {
      expect(client.getServerCapabilities()).toEqual({
        tools: quiet,
        prompts: quiet,
        resources: quiet,
        completions: {},
      });
    }
    expect(await send("subscriptions/listen", { notifications: { toolsListChanged: true } })).toHaveProperty("error");
  });
});

describe("the current version", () => {
  it("names the versions it speaks, so an AI needs no guess", async () => {
    const { result } = await send("server/discover");
    expect(result).toMatchObject({ resultType: "complete", supportedVersions: [CURRENT] });
  });

  it("says how long a list or a text keeps, and never to share it", async () => {
    const [tools, glossary, profile] = await Promise.all([
      send("tools/list"),
      send("resources/read", { uri: "topset://glossary", name: "topset://glossary" }),
      send("resources/read", { uri: "topset://athlete", name: "topset://athlete" }),
    ]);
    expect(tools.result).toMatchObject({ ttlMs: 300_000, cacheScope: "private" });
    expect(glossary.result).toMatchObject({ ttlMs: 3_600_000, cacheScope: "private" });
    expect(profile.result).toMatchObject({ ttlMs: 0, cacheScope: "private" });
  });
});
