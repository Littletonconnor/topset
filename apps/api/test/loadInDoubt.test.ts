// A weight that looks mistyped, 1,850 for 185: kept as logged, left out of every best and target.
import { ExerciseID } from "@topset/schema/ids.ts";
import type { Session } from "@topset/schema/log.ts";
import { GetSessionsOutput } from "@topset/schema/mcp/readTraining.ts";
import { afterEach, beforeEach, describe, expect, it } from "vitest";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { userCaller } from "../src/services/caller.ts";
import { historyOf, loadSessions } from "../src/services/history.ts";
import { listSessions } from "../src/services/sessions.ts";
import { saveSession } from "../src/services/logSession.ts";
import { connectAi, okOf } from "./aiConnection.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { mcpAs } from "./mcpClient.ts";

const athleteId = seededAthleteId(1);
const lifter = userCaller(athleteId);
const LIFT = ExerciseID.parse("barbell-bench-press");
let database: TestDatabase;

beforeEach(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, { id: athleteId, name: "Sam" });
});

afterEach(async () => database.drop());

const bestOf = async () => {
  const loaded = await loadSessions(database.deps, lifter, { exerciseIds: [LIFT], to: "2026-12-31" });
  return Math.max(...(historyOf(loaded).get(LIFT) ?? []).map((exposure) => exposure.e1rm_lb ?? 0));
};

/** The newest bench workout again, its last bench set at 1,850. */
async function mistype(inDoubt: boolean): Promise<Session> {
  const sessions = await listSessions(database.deps, lifter, { from: "2026-11-01", to: "2026-12-31" });
  const session = sessions.find((one) => one.exercises.some((entry) => entry.exercise_id === LIFT));
  if (session === undefined) {
    throw new Error("week3 benches");
  }
  const exercises = session.exercises.map((entry) =>
    entry.exercise_id === LIFT
      ? {
          ...entry,
          sets: entry.sets.map((set, index) =>
            index === entry.sets.length - 1 ? { ...set, load_lb: 1850, load_in_doubt: inDoubt } : set,
          ),
        }
      : entry,
  );
  const saved = { ...session, exercises, rev: session.rev + 1 };
  expect(await saveSession(database.deps, lifter, saved)).toBeNull();
  return saved;
}

describe("a load in doubt", () => {
  it("is never a best, until the lifter says it's right", async () => {
    const before = await bestOf();
    await mistype(true);
    expect(await bestOf()).toBe(before);
    await mistype(false);
    expect(await bestOf()).toBeGreaterThan(1850);
  });

  it("is told to the lifter's AI as in doubt, with no est. max", async () => {
    const { id } = await mistype(true);
    const mcp = mcpAs(database.deps, await connectAi(database.deps, athleteId));
    const read = okOf(await mcp.call("get_sessions", { detail: "sets", exercise_id: LIFT }), GetSessionsOutput);
    const sets = read.sessions.find((one) => one.id === id)?.exercises[0]?.sets ?? [];
    expect(sets.at(-1)).toMatchObject({ load_lb: 1850, load_in_doubt: true, e1rm_lb: null });
    expect(sets.filter((set) => "load_in_doubt" in set)).toHaveLength(1);
  });
});
