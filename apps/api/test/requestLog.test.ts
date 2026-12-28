// What a request leaves behind: one line that explains it, issues for what
// nobody reported, and nothing about who the lifter is or what they lifted.
import { afterAll, beforeAll, beforeEach, describe, expect, it } from "vitest";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import type { Fields, Level, Logger } from "../src/log.ts";
import { devToken } from "../src/services/auth.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { mcpOverHttp } from "./mcpClient.ts";
import { serveApp } from "./serve.ts";
import type { Served } from "./serve.ts";

interface Line {
  readonly level: Level;
  readonly msg: string;
  readonly fields: Fields;
}

const REF = "3f1f9a52-8c1f-4b55-9f7c-2f5f0c7f1a11";
const athlete = { id: seededAthleteId(1), name: "Wilhelmina" };
const auth = { authorization: `Bearer ${devToken(athlete.id)}`, "user-agent": "Topset/612.1 CFNetwork/3860 Darwin/26" };
const lines: Line[] = [];
const logger: Logger = {
  log: (level, msg, fields = {}) => {
    lines.push({ level, msg, fields });
  },
};
let database: TestDatabase;
let served: Served;

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, athlete);
  served = await serveApp(database.deps, logger);
});

beforeEach(() => {
  lines.length = 0;
});

afterAll(async () => {
  await served.close();
  await database.drop();
});

const requests = () => lines.filter((line) => line.msg === "request").map((line) => line.fields);
const send = async (path: string, body: string, method = "POST") =>
  fetch(`${served.url}${path}`, { method, headers: { ...auth, "content-type": "application/json" }, body });

describe("the line a request ends in", () => {
  it("says who called, which build, how it went and what the database took", async () => {
    await fetch(`${served.url}/v1/me`, { headers: auth });
    const [line] = requests();
    expect(line).toMatchObject({ method: "GET", route: "/v1/me", status: 200, caller: "app", app_build: "612.1" });
    expect(Number(line?.db_queries)).toBeGreaterThan(0);
    expect(Number(line?.db_ms)).toBeGreaterThan(0);
  });

  it("answers with the phone's own request reference, and makes one when none is sent", async () => {
    const named = await fetch(`${served.url}/v1/me`, { headers: { ...auth, "X-Topset-Request": REF } });
    const typed = await fetch(`${served.url}/v1/me`, { headers: { ...auth, "X-Topset-Request": athlete.name } });
    expect(named.headers.get("x-topset-request")).toBe(REF);
    expect(typed.headers.get("x-topset-request")).toMatch(/^[0-9a-f-]{36}$/u);
  });

  it("names why a sign-in was refused", async () => {
    await fetch(`${served.url}/v1/me`);
    expect(requests()[0]).toMatchObject({ status: 401, sign_in_refusal: "missing", refusal: "signed_out" });
  });

  it("names the refusal of a record that isn't there", async () => {
    await fetch(`${served.url}/v1/sessions/ses_01JQ0000000000000000000001`, { headers: auth });
    expect(requests()[0]).toMatchObject({ route: "/v1/sessions/:id", status: 404, refusal: "not_found" });
  });

  it("names the route that answered, not a wider one that also fits its path", async () => {
    const paths = ["/v1/friends", "/v1/friends/month", "/v1/friends/challenges", `/v1/friends/${athlete.id}`];
    await Promise.all(paths.map(async (path) => fetch(`${served.url}${path}`, { headers: auth })));
    const routes = requests().map((line) => String(line.route));
    expect(routes.toSorted()).toEqual([
      "/v1/friends",
      "/v1/friends/:id",
      "/v1/friends/challenges",
      "/v1/friends/month",
    ]);
  });

  it("stays quiet about a healthy check of the server", async () => {
    await fetch(`${served.url}/healthz`);
    expect(lines).toEqual([]);
  });
});

describe("what the app sends that the contract refuses", () => {
  it("raises an issue naming the field and the rule", async () => {
    await send("/v1/metrics", JSON.stringify([]));
    const issue = lines.find((line) => line.msg === "app request refused");
    expect(issue).toMatchObject({ level: "warn", fields: { method: "POST", route: "/v1/metrics" } });
    expect(requests()[0]).toMatchObject({ status: 400, invalid_rule: "invalid_type" });
    expect(typeof requests()[0]?.invalid_at).toBe("string");
  });

  it("claims no field when something other than the body was refused", async () => {
    await fetch(`${served.url}/v1/sessions?from=yesterday&to=today`, { headers: auth });
    const issue = lines.find((line) => line.msg === "app request refused");
    expect(String(issue?.fields.err)).toContain("GET /v1/sessions unspecified invalid_input");
  });

  it("says when the body isn't JSON at all", async () => {
    await send("/v1/metrics", "{");
    expect(requests()[0]).toMatchObject({ status: 400, json_unreadable: true });
  });
});

const ai = () => mcpOverHttp(served.url, devToken(athlete.id));

describe("an AI's calls", () => {
  it("names the tool and that it worked", async () => {
    await ai().call("get_athlete");
    expect(requests()[0]).toMatchObject({ route: "/v1", status: 200, tool: "get_athlete", tool_outcome: "ok" });
  });

  it("says which MCP version was asked for when the server refuses it", async () => {
    const headers = { ...auth, accept: "application/json, text/event-stream", "content-type": "application/json" };
    const listTools = async (version: string, params: unknown) =>
      fetch(`${served.url}/v1`, {
        method: "POST",
        headers: { ...headers, "mcp-protocol-version": version },
        body: JSON.stringify({ jsonrpc: "2.0", id: 1, method: "tools/list", params }),
      });
    const versionInMessage = {
      "io.modelcontextprotocol/protocolVersion": "2099-01-01",
      "io.modelcontextprotocol/clientCapabilities": {},
    };
    await listTools("2099-01-01", { _meta: versionInMessage });
    await listTools(athlete.name, {});
    await listTools("2024-01-01", {});
    expect(requests().map((line) => [line.status, line.refusal, line.mcp_version, line.message_refusal])).toEqual([
      [400, "rpc_32022", "2099-01-01", "unsupported_version"],
      [400, "rpc_32602", "other", "version_unexplained"],
      [400, "rpc_32000", "2024-01-01", "unsupported_version"],
    ]);
    expect(lines.map((line) => line.msg)).not.toContain("mcp message failed");
  });

  it("says a message was unreadable without repeating it", async () => {
    await send("/v1", `{"jsonrpc": "${athlete.name}`);
    await fetch(`${served.url}/v1`, {
      method: "POST",
      headers: { ...auth, accept: "application/json, text/event-stream", "content-type": "application/json" },
      body: `{"jsonrpc": "${athlete.name}`,
    });
    expect(requests().map((line) => line.message_refusal)).toEqual(["not_acceptable", "unreadable"]);
    expect(JSON.stringify(lines)).not.toContain(athlete.name);
  });

  it("names the refusal, though the reply is a 200", async () => {
    await ai().call("get_exercise_progress", { exercise_id: 7 });
    const [line] = requests();
    expect(line).toMatchObject({ status: 200, tool: "get_exercise_progress", tool_outcome: "refused" });
    expect(typeof line?.refusal).toBe("string");
  });

  it("says a tool doesn't exist without repeating the name it was asked for", async () => {
    await ai()
      .call(`log_${athlete.name}`)
      .catch(() => null);
    expect(JSON.stringify(lines)).toContain("unknown_tool");
    expect(JSON.stringify(lines)).not.toContain(athlete.name);
  });
});

it("keeps who the lifter is and what they typed out of every line", async () => {
  const typed = ["Wilhelmina", "wil@example.com", "Bulgarian split squat", "315.5", "+15550100"];
  await send("/v1/feedback/fbk_01JQ0000000000000000000001", JSON.stringify({ text: typed.join(" ") }), "PUT");
  await send(`/v1/sessions/${typed[2] ?? ""}`, JSON.stringify({ name: typed[2], load_lb: typed[3] }), "PUT");
  await send(`/v1/metrics?email=${typed[1] ?? ""}`, JSON.stringify([{ value: typed[3], note: typed[0] }]));
  await mcpOverHttp(served.url, devToken(athlete.id)).call("search_exercises", { query: typed.join(" ") });
  expect(requests()).toHaveLength(4);
  const written = JSON.stringify(lines, (_key, value: unknown) =>
    value instanceof Error ? { message: value.message, stack: value.stack } : value,
  );
  expect([athlete.id, devToken(athlete.id), ...typed].filter((secret) => written.includes(secret))).toEqual([]);
});

it("raises an issue when the database can't be reached", async () => {
  const lost = await createTestDatabase();
  const broken = await serveApp(lost.deps, logger);
  await lost.drop();
  const response = await fetch(`${broken.url}/healthz`);
  await broken.close();
  expect(response.status).toBe(503);
  expect(lines.map((line) => [line.level, line.msg])).toContainEqual(["error", "database unreachable"]);
});
