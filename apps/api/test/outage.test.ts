// Supabase going down and coming back, its database and its sign-in, while
// phones and AIs keep calling. Nobody is ever told they are signed out or that
// something is gone, and everything works again without a restart.
import { randomUUID } from "node:crypto";
import { afterAll, afterEach, beforeAll, describe, expect, it } from "vitest";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { openDatabase } from "../src/db/client.ts";
import { keepConnections } from "../src/keepConnections.ts";
import { silentLogger } from "../src/log.ts";
import { READ_TOOLS } from "../src/mcp/readTools.ts";
import { devToken } from "../src/services/auth.ts";
import type { Deps } from "../src/services/caller.ts";
import { openConnections } from "../src/services/health.ts";
import { supabaseVerifier } from "../src/services/supabaseTokens.ts";
import { connectAi } from "./aiConnection.ts";
import { createTestDatabase, SEED_NOW } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { flakyDatabase } from "./flakyDatabase.ts";
import type { FlakyDatabase } from "./flakyDatabase.ts";
import { ROOMY_LIMITS, serveApp } from "./serve.ts";
import type { Served } from "./serve.ts";
import { fakeIssuer, ISSUER } from "./supabaseIssuer.ts";

const POOL = 2;
const athlete = { id: seededAthleteId(1), name: "Wilhelmina" };
const auth = { authorization: `Bearer ${devToken(athlete.id)}` };
const UNREACHABLE = { error: "unreachable", message: "Topset can't be reached right now. Try again in a minute." };

let database: TestDatabase;
let flaky: FlakyDatabase;
let pool: ReturnType<typeof openDatabase>;
let deps: Deps;
let served: Served;

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, athlete);
  flaky = await flakyDatabase(database.url);
  pool = openDatabase({ url: flaky.url, poolMax: POOL });
  deps = { db: pool.db, now: () => SEED_NOW };
  served = await serveApp(deps);
});

afterEach(() => {
  flaky.recover();
});

afterAll(async () => {
  await served.close();
  await pool.close();
  await flaky.close();
  await database.drop();
});

const me = async () => fetch(`${served.url}/v1/me`, { headers: auth });

describe("while the database is down", () => {
  it("the phone hears 'try again', and the next request after it is back works", async () => {
    expect((await me()).status).toBe(200);
    flaky.refuse();
    const answer = await me();
    expect(answer.status).toBe(503);
    expect(answer.headers.get("retry-after")).toBe("60");
    await expect(answer.json()).resolves.toEqual(UNREACHABLE);
    flaky.recover();
    await expect.poll(async () => (await me()).status, { timeout: 10_000 }).toBe(200);
  });

  it("an AI hears that the training is safe, never the query that failed", async () => {
    const tool = READ_TOOLS.find(({ contract }) => contract.name === "get_athlete");
    const caller = await connectAi(deps, athlete.id);
    flaky.refuse();
    await expect(tool?.call({ deps, caller, readsPerMinute: 60, logger: silentLogger }, {})).rejects.toThrow(
      "Topset can't be reached right now. The lifter's training is safe. Try again in a few minutes.",
    );
  });

  it("connections that went silent are cut, so what waited on them fails and new ones work", async () => {
    await openConnections(deps, POOL);
    flaky.goSilent();
    const waiting = me();
    const stop = keepConnections(
      { touch: async () => openConnections(deps, POOL), closed: pool.closedCount, cut: pool.cut },
      silentLogger,
      { everyMs: 50, silentMs: 200 },
    );
    expect((await waiting).status).toBe(503);
    await expect.poll(async () => (await me()).status, { timeout: 10_000 }).toBe(200);
    stop();
  });
});

describe("while Supabase's sign-in is down", () => {
  it("a server that has just started says 'try again', never 'signed out', and lets people in once it is back", async () => {
    const issuer = await fakeIssuer();
    let isDown = true;
    let seconds = Date.now() / 1000;
    const verify = supabaseVerifier({
      issuer: ISSUER,
      keys: async () => (isDown ? Promise.reject(new Error("Supabase is down")) : issuer.keys()),
      now: () => seconds,
    });
    await verify.fetchKeys();
    const signedIn = await serveApp(database.deps, silentLogger, { signIn: { mode: "supabase", verify } });
    const token = await issuer.sign({ sub: randomUUID() });
    const ask = async () => fetch(`${signedIn.url}/v1/sessions`, { headers: { authorization: `Bearer ${token}` } });
    const answer = await ask();
    expect(answer.status).toBe(503);
    expect(answer.headers.get("www-authenticate")).toBeNull();
    isDown = false;
    seconds += 5;
    expect((await ask()).status).not.toBe(503);
    await signedIn.close();
  });
});

describe("the mark that says Topset answered", () => {
  // The phone believes an answer only with it: the host's own error page for a server that is down is a 404 too.
  it("is on every refusal, whichever part of the server made it", async () => {
    const tight = await serveApp(deps, silentLogger, { limits: { ...ROOMY_LIMITS, maxBodyBytes: 10 } });
    const big = { method: "PUT", headers: auth, body: "x".repeat(100) };
    const answers = await Promise.all([
      fetch(`${tight.url}/v1/me`),
      fetch(`${tight.url}/v1/no-such-thing`, { headers: auth }),
      fetch(`${tight.url}/v1/me`, big),
      fetch(`${tight.url}/v1/sessions?from=nonsense`, { headers: auth }),
    ]);
    flaky.refuse();
    const down = await fetch(`${tight.url}/v1/me`, { headers: auth });
    await tight.close();
    expect(answers.map(({ status }) => status)).toEqual([401, 404, 413, 400]);
    expect([...answers, down].filter(({ headers }) => headers.get("x-topset-request") === null)).toEqual([]);
  });
});
