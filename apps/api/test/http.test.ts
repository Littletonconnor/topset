import { Athlete } from "@topset/schema/athlete.ts";
import { Session } from "@topset/schema/log.ts";
import { SessionList } from "@topset/schema/routes.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { devToken } from "../src/services/auth.ts";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { serveApp } from "./serve.ts";
import type { Served } from "./serve.ts";

let database: TestDatabase;
let served: Served;
const athlete = { id: seededAthleteId(1), name: "Sam" };
const Listed = SessionList;
const auth = { authorization: `Bearer ${devToken(athlete.id)}` };

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, athlete);
  served = await serveApp(database.deps);
});

afterAll(async () => {
  await served.close();
  await database.drop();
});

describe("app links", () => {
  it("lets the iPhone app claim /open/*, friend links and program links", async () => {
    const response = await fetch(`${served.url}/.well-known/apple-app-site-association`);
    expect(response.headers.get("content-type")).toContain("application/json");
    const components = ["/open/*", "/f/*", "/p/*"].map((path) => ({ "/": path }));
    expect(await response.json()).toEqual({
      applinks: { details: [{ appIDs: ["ZB22VWXUUQ.app.topset.Topset"], components }] },
    });
  });

  it("shows a page with a button into the app where the app has not claimed the link", async () => {
    const response = await fetch(`${served.url}/open/proposals/prp_01M9M8WRD0095EP8N987ANRJAA`);
    expect(response.status).toBe(200);
    expect(await response.text()).toContain('href="topset://proposals/prp_01M9M8WRD0095EP8N987ANRJAA"');
  });

  it("answers 404 for anything else under /open", async () => {
    const bad = ["/open/settings/prp_01M9M8WRD0095EP8N987ANRJAA", "/open/reports/%22%3E%3Cscript%3E"];
    const statuses = await Promise.all(bad.map(async (path) => (await fetch(`${served.url}${path}`)).status));
    expect(statuses).toEqual([404, 404]);
  });

  it("answers a cut-short link with a page, not JSON", async () => {
    const reply = await fetch(`${served.url}/open/proposals/prp_01M9`);
    expect(await reply.text()).toContain("<h1>Check this link</h1>");
  });
});

describe("pages outside the app", () => {
  it.each([
    ["/privacy", "<h1>Privacy</h1>"],
    ["/terms", "<h1>Terms of use</h1>"],
    ["/support", "<h1>Help</h1>"],
    ["/ai", "<h1>Topset with your AI</h1>"],
  ])("serves %s without signing in, with a way to write to Topset", async (path, heading) => {
    const response = await fetch(`${served.url}${path}`);
    expect(response.status).toBe(200);
    expect(response.headers.get("content-type")).toContain("text/html");
    const page = await response.text();
    expect(page).toContain(heading);
    expect(page).toContain("mailto:support@gettopset.app");
  });
});

describe("sign-in and health", () => {
  it("answers the health check when the database is up", async () => {
    const response = await fetch(`${served.url}/healthz`);
    expect(response.status).toBe(200);
    expect(await response.json()).toEqual({ ok: true });
  });

  it("refuses /v1 without a token, with a Bearer challenge", async () => {
    const response = await fetch(`${served.url}/v1/me`);
    expect(response.status).toBe(401);
    expect(response.headers.get("www-authenticate")).toBe('Bearer realm="topset"');
  });

  it("refuses a dev token for an athlete that does not exist", async () => {
    const stranger = devToken(seededAthleteId(99));
    const response = await fetch(`${served.url}/v1/me`, { headers: { authorization: `Bearer ${stranger}` } });
    expect(response.status).toBe(401);
  });
});

describe("routes under /v1", () => {
  it("returns the signed-in athlete in the contract's shape", async () => {
    const response = await fetch(`${served.url}/v1/me`, { headers: auth });
    const body = Athlete.parse(await response.json());
    expect(body.id).toBe(athlete.id);
    expect(body.display_name).toBe("Sam");
  });

  it("lists week 3's sessions, each a valid Session", async () => {
    const response = await fetch(`${served.url}/v1/sessions?from=2026-12-14&to=2026-12-20`, { headers: auth });
    const { sessions } = Listed.parse(await response.json());
    expect(sessions.map((session) => [session.local_date, session.name])).toEqual([["2026-12-14", "Upper A"]]);
    expect(sessions[0]?.exercises.map((exercise) => exercise.sets.length)).toEqual([3, 3]);
  });

  it("stores a session with PUT, deletes it with DELETE, and restores it with PUT", async () => {
    const listed = await fetch(`${served.url}/v1/sessions?from=2026-12-14&to=2026-12-14`, { headers: auth });
    const [first] = Listed.parse(await listed.json()).sessions;
    if (first === undefined) {
      throw new Error("week3 seeds a session on 14 Dec");
    }
    const edited = { ...first, note: "Felt quick." };
    const url = `${served.url}/v1/sessions/${first.id}`;
    const put = await fetch(url, {
      method: "PUT",
      headers: { ...auth, "content-type": "application/json" },
      body: JSON.stringify(edited),
    });
    expect(put.status).toBe(204);
    const read = Session.parse(await (await fetch(url, { headers: auth })).json());
    expect([read.note, read.rev]).toEqual(["Felt quick.", 1]);
    expect((await fetch(url, { method: "DELETE", headers: auth })).status).toBe(204);
    expect((await fetch(url, { headers: auth })).status).toBe(404);
    const restored = await fetch(url, {
      method: "PUT",
      headers: { ...auth, "content-type": "application/json" },
      body: JSON.stringify(edited),
    });
    expect(restored.status).toBe(204);
    expect(Session.parse(await (await fetch(url, { headers: auth })).json()).deleted_at).toBeNull();
  });

  it("answers a body that is not JSON with 400", async () => {
    const response = await fetch(`${served.url}/v1/sessions/ses_x`, {
      method: "PUT",
      headers: { ...auth, "content-type": "application/json" },
      body: "{not json",
    });
    expect(response.status).toBe(400);
  });
});

describe("the MCP endpoint", () => {
  it("answers an MCP initialize at /v1", async () => {
    const response = await fetch(`${served.url}/v1`, {
      method: "POST",
      headers: { ...auth, "content-type": "application/json", accept: "application/json, text/event-stream" },
      body: JSON.stringify({
        jsonrpc: "2.0",
        id: 1,
        method: "initialize",
        params: { protocolVersion: "2025-11-25", capabilities: {}, clientInfo: { name: "test", version: "1" } },
      }),
    });
    expect(response.status).toBe(200);
    expect(await response.json()).toMatchObject({ result: { serverInfo: { name: "topset" } } });
  });
});

describe("proposals and undo for the lifter", () => {
  it("lists pending drafts, answers 404 for an unknown one, and refuses a malformed status", async () => {
    const listed = await fetch(`${served.url}/v1/proposals`, { headers: auth });
    expect(listed.status).toBe(200);
    expect(await listed.json()).toEqual({ proposals: [] });
    const unknown = await fetch(`${served.url}/v1/proposals/prp_01M8QEDC000000000000000009/accept`, {
      method: "POST",
      headers: auth,
    });
    expect(unknown.status).toBe(404);
    expect((await fetch(`${served.url}/v1/proposals?status=maybe`, { headers: auth })).status).toBe(400);
  });

  it("answers 404 to undo a change that doesn't exist", async () => {
    const response = await fetch(`${served.url}/v1/changes/chg_01M8QEDC000000000000000009/undo`, {
      method: "POST",
      headers: auth,
    });
    expect(response.status).toBe(404);
  });
});

describe("restoring a phone", () => {
  it("names the newest earlier workout's date, so a restoring phone can page back to the first", async () => {
    const before = await fetch(`${served.url}/v1/sessions?from=2000-01-01&to=2026-12-13`, { headers: auth });
    const older = Listed.parse(await before.json());
    const newest = older.sessions
      .map((session) => session.local_date)
      .toSorted()
      .at(-1);
    expect(newest).toBeDefined();
    const page = await fetch(`${served.url}/v1/sessions?from=2026-12-14&to=2026-12-20`, { headers: auth });
    expect(Listed.parse(await page.json()).earlier).toBe(newest);
    expect(older.earlier).toBeNull();
  });
});
