// The heaviest reads stay inside the MCP read budget in AGENTS.md (p95 at most
// 300 ms) for a lifter with years of history. Every summary and progress read
// walks the whole history once, because a PR is judged against all of it, so
// this seeds two years: about 400 sessions and 9,600 sets on top of week3. A
// lighter off day reads that history too, for each lift's planned load, and
// stays inside the write budget (p95 at most 500 ms).
import { sql } from "drizzle-orm";
import { ProgramID, VersionID } from "@topset/schema/ids.ts";
import type { Rpe } from "@topset/schema/primitives.ts";
import { addDays } from "@topset/training/weeks.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { userCaller } from "../src/services/caller.ts";
import type { Caller } from "../src/services/caller.ts";
import { saveSession } from "../src/services/logSession.ts";
import { newId } from "../src/services/ids.ts";
import { completedSession, seededAthleteId } from "../scripts/seeds/build.ts";
import type { Lift } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { mcpAs } from "./mcpClient.ts";
import { connectAi } from "./aiConnection.ts";

const MCP_READ_P95_MS = 300;
const MCP_WRITE_P95_MS = 500;
const CALLS = 20;
/** A connection may write 10 times a minute and the clock stands still: one check, a warm-up and 8 timed. */
const WRITE_CALLS = 8;
const WEEKS = 104;
/** 21 sequential calls of a few hundred ms each need more than Vitest's 5 s default. */
const TIMEOUT_MS = 30_000;
const LIFTS = ["back-squat", "barbell-bench-press", "barbell-row", "romanian-deadlift", "overhead-press", "leg-press"];

let database: TestDatabase;
const athleteId = seededAthleteId(1);

/** Week w, day d: six lifts of four sets, loads creeping up so PRs keep landing. */
function lifts(week: number, day: number): Lift[] {
  const rpe: Rpe = 8;
  return LIFTS.map((exercise, i) => {
    const load = 95 + i * 10 + week + day * 5;
    return [exercise, [0, 1, 2, 3].map(() => [load, 8, rpe] as const)];
  });
}

async function seedTwoYears(): Promise<void> {
  const id = newId;
  const program = { id: id("prg", ProgramID), version: id("ver", VersionID) };
  const start = addDays("2026-11-30", -7 * WEEKS);
  const sessions = Array.from({ length: WEEKS * 4 }, (_, n) => {
    const week = Math.floor(n / 4);
    const day = n % 4;
    const date = addDays(start, week * 7 + day * 2);
    const plan = { athlete: athleteId, program, name: `Day ${day + 1}`, dayKey: `old-${day}`, week, date };
    return completedSession({ ...plan, lifts: lifts(week, day) }, id);
  });
  const caller = userCaller(athleteId);
  await Promise.all(sessions.map(async (session) => saveSession(database.deps, caller, session)));
}

/** The AI connection every call runs as. */
let ai: Caller;

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, { id: athleteId, name: "Sam" });
  await seedTwoYears();
  ai = await connectAi(database.deps, athleteId);
  // A live database's autovacuum analyzes after bulk writes. Without it the
  // planner still thinks the tables are empty and picks plans no user would get.
  await database.deps.db.execute(sql`analyze`);
}, 120_000);

afterAll(async () => database.drop());

/**
 * The median of `calls` sequential calls after one warm-up, in milliseconds, held to a p95 budget. Of twenty calls on
 * CI's shared runner, the p95 is the second slowest, which measured the runner as often as the code; a slower read
 * slows the median too.
 */
async function median(call: (index: number) => Promise<unknown>, calls = CALLS): Promise<number> {
  const runs = Array.from({ length: calls + 1 }, (_, index) => index);
  const durations = await runs.reduce<Promise<number[]>>(async (previous, index) => {
    const done = await previous;
    const started = performance.now();
    await call(index);
    return [...done, performance.now() - started];
  }, Promise.resolve([]));
  const sorted = durations.slice(1).toSorted((a, b) => a - b);
  return sorted[Math.floor((sorted.length - 1) / 2)] ?? Number.NaN;
}

const mcp = () => mcpAs(database.deps, ai);

/** An off day: every load on today's Lower A 10% lighter. A new key each time, so none is a replay. */
const lighter = async (index: number) =>
  mcp().call("propose_session_adjustment", {
    date: "2026-12-15",
    changes: [{ op: "scale_load", pct: -10 }],
    reason: "Slept badly, a lighter day",
    idempotency_key: `latency-${index}`,
  });

describe("two years of history", () => {
  it(
    "get_training_summary for the block with series",
    async () => {
      const result = await mcp().call("get_training_summary", { period: "this_block", series: true });
      expect(result.isError ?? false).toBe(false);
      expect(
        await median(async () => mcp().call("get_training_summary", { period: "this_block", series: true })),
      ).toBeLessThanOrEqual(MCP_READ_P95_MS);
    },
    TIMEOUT_MS,
  );

  it(
    "get_exercise_progress over two years",
    async () => {
      expect(
        await median(async () => mcp().call("get_exercise_progress", { exercise_id: "back-squat", weeks: 104 })),
      ).toBeLessThanOrEqual(MCP_READ_P95_MS);
    },
    TIMEOUT_MS,
  );

  it(
    "get_sessions with every set",
    async () => {
      expect(
        await median(async () => mcp().call("get_sessions", { detail: "sets", limit: 50, period: "last_28_days" })),
      ).toBeLessThanOrEqual(MCP_READ_P95_MS);
    },
    TIMEOUT_MS,
  );

  it(
    "a lighter day, which reads each lift's planned load",
    async () => {
      expect((await lighter(-1)).isError ?? false).toBe(false);
      expect(await median(lighter, WRITE_CALLS)).toBeLessThanOrEqual(MCP_WRITE_P95_MS);
    },
    TIMEOUT_MS,
  );
});
