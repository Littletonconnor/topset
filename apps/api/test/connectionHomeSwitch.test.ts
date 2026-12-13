// Post findings to Home: the lifter's switch on each AI connection, set in
// the app without signing in again, which grants or withholds home:write.
import { AiConnection } from "@topset/schema/audit.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { devToken } from "../src/services/auth.ts";
import { userCaller } from "../src/services/caller.ts";
import { connectionCaller } from "../src/services/connections.ts";
import { connectAi } from "./aiConnection.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { serveApp } from "./serve.ts";
import type { Served } from "./serve.ts";

let database: TestDatabase;
let served: Served;
const athlete = { id: seededAthleteId(1), name: "Sam" };
const lifter = userCaller(athlete.id);
const headers = { authorization: `Bearer ${devToken(athlete.id)}`, "content-type": "application/json" };

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, athlete);
  served = await serveApp(database.deps);
});

afterAll(async () => {
  await served.close();
  await database.drop();
});

const call = async (method: string, path: string, body?: unknown) =>
  fetch(`${served.url}${path}`, { method, headers, ...(body === undefined ? {} : { body: JSON.stringify(body) }) });

function missing(): never {
  throw new Error("connectAi always makes a connection");
}

describe("Post findings to Home", () => {
  it("turns posting to Home on and off without signing in again, and keeps it when an older app leaves it out", async () => {
    const claude = await connectAi(database.deps, athlete.id, { scopes: ["training:read", "notes:write"] });
    const id = claude.connection?.connectionId ?? missing();
    expect(claude.connection?.scopes).not.toContain("home:write");
    const put = async (preferences: object) =>
      AiConnection.parse(await (await call("PUT", `/v1/connections/${id}/preferences`, preferences)).json());

    const on = await put({ auto_accept: "off", save_reports: true, shares_health: true, posts_to_home: true });
    expect(on).toMatchObject({ posts_to_home: true, scopes: ["training:read", "notes:write", "home:write"] });
    expect((await connectionCaller(database.deps, lifter, id))?.connection?.scopes).toContain("home:write");

    const kept = await put({ auto_accept: "off", save_reports: true, shares_health: true });
    expect(kept.posts_to_home).toBe(true);

    await put({ auto_accept: "off", save_reports: true, shares_health: true, posts_to_home: false });
    expect((await connectionCaller(database.deps, lifter, id))?.connection?.scopes).not.toContain("home:write");
  });
});
