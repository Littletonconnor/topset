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
/** Someone whose AI calls from the same address as a broken connection. */
const sharer = { id: seededAthleteId(2), name: "Kim" };
const auth = { authorization: `Bearer ${devToken(athlete.id)}` };

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, athlete);
  await seedWeek3(database.deps, sharer);
  served = await serveApp(database.deps, undefined, {
    limits: { anonymousPerMinute: 3, lifterPerMinute: 5, maxBodyBytes: 2000 },
  });
});

afterAll(async () => {
  await served.close();
  await database.drop();
});

/** Makes `n` calls one after another, so each sees the counts the last one left. */
async function inTurn<T>(n: number, call: (i: number) => Promise<T>): Promise<T[]> {
  return Array.from({ length: n }, (_, i) => i).reduce<Promise<T[]>>(
    async (done, i) => [...(await done), await call(i)],
    Promise.resolve([]),
  );
}

const get = async (path: string, headers: Record<string, string>) => fetch(`${served.url}${path}`, { headers });

describe("request limits", () => {
  it("slows one address that keeps calling pages, and leaves other addresses alone", async () => {
    const from = { "cf-connecting-ip": "203.0.113.1" };
    const statuses = await inTurn(4, async () => (await get("/privacy", from)).status);
    expect(statuses).toEqual([200, 200, 200, 429]);
    const refused = await get("/privacy", from);
    expect(Number(refused.headers.get("retry-after"))).toBeGreaterThan(0);
    expect(await refused.json()).toMatchObject({ error: "rate_limited" });
    expect((await get("/privacy", { "cf-connecting-ip": "203.0.113.2" })).status).toBe(200);
  });

  it("slows an address that keeps failing to sign in, and still lets in the lifters who share it", async () => {
    const from = { "cf-connecting-ip": "203.0.113.3", authorization: "Bearer nope" };
    const statuses = await inTurn(4, async () => (await get("/v1/me", from)).status);
    expect(statuses).toEqual([401, 401, 401, 429]);
    expect((await get("/v1/me", { ...from, authorization: `Bearer ${devToken(sharer.id)}` })).status).toBe(200);
  });

  it("counts a signed-in lifter's requests against the lifter, wherever they come from", async () => {
    const statuses = await inTurn(
      6,
      async (i) => (await get("/v1/me", { ...auth, "cf-connecting-ip": `198.51.100.${i}` })).status,
    );
    expect(statuses).toEqual([200, 200, 200, 200, 200, 429]);
  });

  it("refuses a body over the limit with 413", async () => {
    const response = await fetch(`${served.url}/v1/sessions/ses_01M9M8WRD0095EP8N987ANRJAA`, {
      method: "PUT",
      headers: { ...auth, "content-type": "application/json", "cf-connecting-ip": "198.51.100.200" },
      body: JSON.stringify({ note: "x".repeat(5000) }),
    });
    expect(response.status).toBe(413);
  });
});
