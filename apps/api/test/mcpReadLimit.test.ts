// The read limit: 60 reads a minute per connection, refilled one a second.
// Writes have their own limit and don't spend reads; another connection, or
// another athlete's, has its own bucket.
import type { AthleteID } from "@topset/schema/ids.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import type { Caller } from "../src/services/caller.ts";
import { READS_PER_MINUTE } from "../src/services/readLimit.ts";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { connectAi, errorOf, okOf, write } from "./aiConnection.ts";
import { createTestDatabase, SEED_NOW } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { mcpAs } from "./mcpClient.ts";
import * as log from "@topset/schema/mcp/writeLog.ts";
import { GetAthleteOutput } from "@topset/schema/mcp/readPlan.ts";

let database: TestDatabase;
const ana: AthleteID = seededAthleteId(1);
const ben: AthleteID = seededAthleteId(2);
let clock = SEED_NOW.getTime();

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, { id: ana, name: "Ana" });
  await seedWeek3(database.deps, { id: ben, name: "Ben" });
});

afterAll(async () => database.drop());

/** The handler with the real limit and a clock this file moves. */
const as = (caller: Caller) =>
  mcpAs({ ...database.deps, now: () => new Date(clock) }, caller, { readsPerMinute: READS_PER_MINUTE });

async function spend(caller: Caller, reads: number): Promise<void> {
  const mcp = as(caller);
  const results = await Promise.all(Array.from({ length: reads }, async () => mcp.call("get_athlete")));
  expect(results.filter((result) => result.isError === true)).toEqual([]);
}

describe("60 reads a minute", () => {
  it("answers rate_limited past 60, and one more a second after", async () => {
    const claude = await connectAi(database.deps, ana);
    await spend(claude, READS_PER_MINUTE);
    const refused = errorOf(await as(claude).call("get_program"), "rate_limited");
    expect(refused.details).toEqual({ retry_after_s: 1 });
    clock += 1000;
    okOf(await as(claude).call("get_athlete"), GetAthleteOutput);
    errorOf(await as(claude).call("get_athlete"), "rate_limited");
    clock += 60_000;
    await spend(claude, READS_PER_MINUTE);
  });

  it("keeps each connection's reads apart, and writes still land when reads run out", async () => {
    const claude = await connectAi(database.deps, ana);
    await spend(claude, READS_PER_MINUTE);
    const note = { target: { type: "exercise", id: "back-squat" }, kind: "note", body: "Brace before the descent." };
    expect(okOf(await as(claude).call("add_note", { ...note, ...write() }), log.AddNoteOutput).status).toBe("saved");
    await spend(await connectAi(database.deps, ana, { name: "ChatGPT" }), 1);
    await spend(await connectAi(database.deps, ben), 1);
  });

  it("counts reading the profile resource", async () => {
    const claude = await connectAi(database.deps, ana);
    await spend(claude, READS_PER_MINUTE);
    await expect(as(claude).rpc("resources/read", { uri: "topset://athlete" })).rejects.toThrow(/reads in a minute/);
  });
});
