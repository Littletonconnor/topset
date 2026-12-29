// Emails left on gettopset.app: anyone joins once, from any page, and only
// Topset's developer reads the list, through list_early_access.
import { ToolError } from "@topset/schema/mcp/envelope.ts";
import { ListEarlyAccessOutput } from "@topset/schema/mcp/earlyAccess.ts";
import { afterAll, beforeAll, beforeEach, describe, expect, it } from "vitest";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { earlyAccess } from "../src/db/earlyAccess.ts";
import { userCaller } from "../src/services/caller.ts";
import { deleteAccount } from "../src/services/deleteAccount.ts";
import { joinEarlyAccess, listEarlyAccess } from "../src/services/earlyAccess.ts";
import { connectAi } from "./aiConnection.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { mcpAs } from "./mcpClient.ts";
import { ROOMY_LIMITS, serveApp } from "./serve.ts";
import type { Served } from "./serve.ts";

let database: TestDatabase;
let served: Served;
const developer = seededAthleteId(1);
const ana = seededAthleteId(2);
/** Deletes their account, so no other test may need them. */
const leaver = seededAthleteId(3);

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, { id: developer, name: "Dev" });
  await seedWeek3(database.deps, { id: ana, name: "Ana" });
  await seedWeek3(database.deps, { id: leaver, name: "Lee" });
  served = await serveApp(database.deps);
});

beforeEach(async () => {
  await database.deps.db.delete(earlyAccess);
});

afterAll(async () => {
  await served.close();
  await database.drop();
});

async function join(body: unknown, url = served.url): Promise<Response> {
  return fetch(`${url}/early-access`, {
    method: "POST",
    headers: { "content-type": "application/json", origin: "https://gettopset.app" },
    body: JSON.stringify(body),
  });
}

async function list(args: Record<string, unknown> = {}) {
  const caller = await connectAi(database.deps, developer);
  const result = await mcpAs(database.deps, caller, { developers: [developer] }).call("list_early_access", args);
  return ListEarlyAccessOutput.parse(result.structuredContent);
}

const joined = (email: string, from: "tiktok" | null, at: string) => ({
  email,
  joinedFrom: from,
  createdAt: new Date(at),
});

const joinWithRoomForOne = async (email: string) => joinEarlyAccess(database.deps, { email, from: null }, 1);

describe("joining", () => {
  it("keeps one person once, with the link that first brought them, and answers the same both times", async () => {
    expect((await join({ email: "Sam@Example.com ", from: "tiktok" })).status).toBe(204);
    expect((await join({ email: "sam@example.com", from: "reddit" })).status).toBe(204);
    expect((await list()).people).toMatchObject([{ email: "sam@example.com", from: "tiktok" }]);
  });

  it("lets someone join from a link nobody at Topset made", async () => {
    expect((await join({ email: "sam@example.com", from: "<script>" })).status).toBe(204);
    expect((await list()).people).toMatchObject([{ from: null }]);
  });

  it("refuses what isn't an email", async () => {
    const answers = await Promise.all([join({ email: "sam" }), join({}), join(null)]);
    expect(answers.map((answer) => answer.status)).toEqual([400, 400, 400]);
    expect((await list()).total).toBe(0);
  });

  it("stops for the day at its ceiling", async () => {
    expect(await joinWithRoomForOne("one@example.com")).toBeNull();
    expect(await joinWithRoomForOne("two@example.com")).toMatchObject({ error: { code: "rate_limited" } });
  });
});

describe("the website's page", () => {
  it("may ask first, and may read the answer", async () => {
    const asked = await fetch(`${served.url}/early-access`, {
      method: "OPTIONS",
      headers: {
        origin: "https://gettopset.app",
        "access-control-request-method": "POST",
        "access-control-request-headers": "content-type",
      },
    });
    expect(asked.status).toBe(204);
    expect(asked.headers.get("access-control-allow-headers")).toBe("Content-Type");
    expect((await join({ email: "sam@example.com" })).headers.get("access-control-allow-origin")).toBe("*");
  });

  it("can read that it asked too often", async () => {
    const strict = await serveApp(database.deps, undefined, { limits: { ...ROOMY_LIMITS, anonymousPerMinute: 1 } });
    await join({ email: "sam@example.com" }, strict.url);
    const refused = await join({ email: "kim@example.com" }, strict.url);
    await strict.close();
    expect(refused.status).toBe(429);
    expect(refused.headers.get("access-control-allow-origin")).toBe("*");
  });

  it("is the only address other sites can read", async () => {
    const page = await fetch(`${served.url}/privacy`, { headers: { origin: "https://gettopset.app" } });
    expect(page.headers.get("access-control-allow-origin")).toBeNull();
  });
});

describe("reading the list", () => {
  beforeEach(async () => {
    await database.deps.db
      .insert(earlyAccess)
      .values([
        joined("a@example.com", "tiktok", "2026-12-14T10:00:00Z"),
        joined("b@example.com", "tiktok", "2026-12-14T11:00:00Z"),
        joined("c@example.com", null, "2026-12-14T11:00:00Z"),
        joined("d@example.com", "tiktok", "2026-12-14T12:00:00Z"),
        joined("e@example.com", null, "2026-12-14T13:00:00Z"),
      ]);
  });

  it("counts everyone by where they came from", async () => {
    const all = await list();
    expect(all).toMatchObject({ total: 5, headline: "5 people waiting for Topset, newest first." });
    expect(all.by_source).toEqual([
      { from: "tiktok", people: 3 },
      { from: null, people: 2 },
    ]);
  });

  it("pages without repeating or missing anyone who joined at the same moment", async () => {
    const first = await list({ limit: 2 });
    const second = await list({ limit: 2, cursor: first.next_cursor });
    const third = await list({ limit: 2, cursor: second.next_cursor });
    const letters = [first, second, third].flatMap((page) => page.people.map((person) => person.email.charAt(0)));
    expect(letters).toEqual(["e", "d", "c", "b", "a"]);
    expect(third.next_cursor).toBeNull();
  });

  it("leaves out who was seen, and still counts them", async () => {
    const newest = await list({ since: "2026-12-14T12:00:00.000Z" });
    expect(newest.people.map((person) => person.email)).toEqual(["e@example.com"]);
    expect(newest.total).toBe(5);
  });

  it("is for the developer only", async () => {
    const caller = await connectAi(database.deps, ana);
    const client = mcpAs(database.deps, caller, { developers: [developer] });
    expect((await client.listTools()).map((tool) => tool.name)).not.toContain("list_early_access");
    const refused = await listEarlyAccess(database.deps, caller, { limit: 10 });
    expect(ToolError.parse(refused).error.code).toBe("not_owner");
  });
});

it("forgets the email of someone who deletes their account", async () => {
  await join({ email: "lee@example.com" });
  await join({ email: "sam@example.com" });
  await deleteAccount(database.deps, { ...userCaller(leaver), email: "lee@example.com" });
  expect((await list()).people.map((person) => person.email)).toEqual(["sam@example.com"]);
});
