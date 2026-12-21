// A new lifter's first week as their AI sees it: a profile with no name and
// no training days, an AI connected before any workout, a program it drafts
// and the lifter accepts, the first workout, and the next week's check-in.
import { ProgramID } from "@topset/schema/ids.ts";
import { GetAthleteOutput, GetProgramOutput } from "@topset/schema/mcp/readPlan.ts";
import { GetHomeContextOutput } from "@topset/schema/mcp/writeHome.ts";
import { ProposeProgramOutput } from "@topset/schema/mcp/writeProgram.ts";
import { eq } from "drizzle-orm";
import { afterAll, beforeAll, expect, it } from "vitest";
import { completedSession, idMaker, seededAthleteId } from "../scripts/seeds/build.ts";
import { programs } from "../src/db/programs.ts";
import { saveAthlete } from "../src/services/athletes.ts";
import { userCaller } from "../src/services/caller.ts";
import type { Caller, Deps } from "../src/services/caller.ts";
import { acceptProposal } from "../src/services/decideProposal.ts";
import { saveSession } from "../src/services/logSession.ts";
import { connectAi, okOf, write } from "./aiConnection.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { mcpAs } from "./mcpClient.ts";

let database: TestDatabase;
let deps: Deps;
let connection: Caller;
const athleteId = seededAthleteId(11);
const lifter = userCaller(athleteId);
/** Tuesday 15 Dec, 2 pm in Chicago: the day they sign up. */
let now = new Date("2026-12-15T20:00:00Z");

const ai = () => mcpAs(deps, connection);

/** Two full-body days for a new lifter, every group at its range or the 2 sets under it a new lifter may start at. */
const FIRST_PROGRAM = {
  name: "Full Body 2x",
  goal: "muscle",
  weeks: 6,
  start_on: "2026-12-15",
  days: [
    {
      name: "Day A",
      weekday: "tue",
      prescriptions: [
        { exercise_id: "back-squat", sets: 4, reps: { min: 8, max: 10 }, target: { kind: "rpe" } },
        { exercise_id: "barbell-bench-press", sets: 4, reps: { min: 8, max: 10 }, target: { kind: "rpe" } },
        { exercise_id: "lat-pulldown", sets: 4, reps: { min: 8, max: 12 }, target: { kind: "rpe" } },
        { exercise_id: "seated-leg-curl", sets: 4, reps: { min: 10, max: 15 }, target: { kind: "rpe" } },
        { exercise_id: "dumbbell-lateral-raise", sets: 4, reps: { min: 12, max: 20 }, target: { kind: "rpe" } },
        { exercise_id: "face-pull", sets: 3, reps: { min: 12, max: 20 }, target: { kind: "rpe" } },
        { exercise_id: "incline-dumbbell-curl", sets: 4, reps: { min: 10, max: 15 }, target: { kind: "rpe" } },
        { exercise_id: "standing-calf-raise", sets: 3, reps: { min: 10, max: 15 }, target: { kind: "rpe" } },
      ],
    },
    {
      name: "Day B",
      weekday: "sat",
      prescriptions: [
        { exercise_id: "back-squat", sets: 4, reps: { min: 8, max: 10 }, target: { kind: "rpe" } },
        { exercise_id: "dumbbell-bench-press", sets: 4, reps: { min: 8, max: 12 }, target: { kind: "rpe" } },
        { exercise_id: "seated-cable-row", sets: 4, reps: { min: 8, max: 12 }, target: { kind: "rpe" } },
        { exercise_id: "romanian-deadlift", sets: 3, reps: { min: 8, max: 12 }, target: { kind: "rpe" } },
        { exercise_id: "cable-lateral-raise", sets: 4, reps: { min: 12, max: 20 }, target: { kind: "rpe" } },
        { exercise_id: "triceps-rope-pushdown", sets: 4, reps: { min: 10, max: 15 }, target: { kind: "rpe" } },
        { exercise_id: "standing-calf-raise", sets: 3, reps: { min: 10, max: 15 }, target: { kind: "rpe" } },
      ],
    },
  ],
};

beforeAll(async () => {
  database = await createTestDatabase();
  deps = { ...database.deps, now: () => now };
  // Setup's name and Your week were skipped, so the phone sends its stand-ins.
  await saveAthlete(deps, lifter, {
    display_name: "Lifter",
    tz: "America/Chicago",
    experience: "new",
    goal: "muscle",
    goal_note: null,
    schedule: { days: [], session_minutes: 60 },
    constraints: [],
    bodyweight_lb: null,
    birth_year: null,
    sex: null,
  });
  connection = await connectAi(deps, athleteId);
});

afterAll(async () => database.drop());

/** Day one: the AI is told what setup skipped, and nothing is due before any training. */
async function dayOne() {
  const athlete = okOf(await ai().call("get_athlete"), GetAthleteOutput);
  expect(athlete.headline).toBe("New lifter, training for muscle, training days not set, 60 min.");
  expect(athlete.caveats).toEqual(
    expect.arrayContaining([expect.stringContaining("No name given"), expect.stringContaining("any_days")]),
  );
  const home = okOf(await ai().call("get_home_context"), GetHomeContextOutput);
  expect(home.due).toEqual([]);
}

/** Day one: the first program goes for review without calling them by the stand-in name. */
async function firstProgram() {
  const sent = okOf(
    await ai().call("propose_program", { program: FIRST_PROGRAM, ...write("A first block to learn the lifts") }),
    ProposeProgramOutput,
  );
  expect(sent.message).toMatch(
    /^Sent to the app for review\. Nothing changes until the lifter accepts it; accepting starts it on \d+ \w+\.$/,
  );
  const accepted = await acceptProposal(deps, lifter, { id: sent.proposal.id });
  expect(accepted).toEqual(expect.objectContaining({ status: "accepted" }));
}

/** Day two: a lift new to a day says its start comes from the e1RM already logged. */
async function firstWorkout() {
  const plan = okOf(await ai().call("get_program"), GetProgramOutput);
  const id = ProgramID.parse(plan.program.id);
  const [row] = await deps.db.select().from(programs).where(eq(programs.id, id));
  if (row === undefined) {
    throw new Error("The accepted program is active");
  }
  const session = completedSession(
    {
      athlete: athleteId,
      program: { id, version: row.currentVersionId },
      name: "Day A",
      dayKey: "day-a",
      week: 1,
      date: "2026-12-15",
      lifts: [
        [
          "back-squat",
          [
            [95, 10, 6],
            [115, 10, 7],
            [115, 9, 8],
          ],
        ],
        [
          "barbell-bench-press",
          [
            [95, 10, 7],
            [95, 9, 8],
            [95, 8, 8],
          ],
        ],
      ],
    },
    idMaker(),
  );
  await saveSession(deps, lifter, session);
  now = new Date("2026-12-16T15:00:00Z");
  const after = okOf(await ai().call("get_program"), GetProgramOutput);
  const dayB = after.days.find((day) => day.day_key === "day-b")?.slots[0];
  expect(dayB?.next?.because).toMatch(/^Est\. max \d+\. Start at \d+\.$/);
}

/** The next week: the first week's check-in is due. */
async function nextWeek() {
  now = new Date("2026-12-22T15:00:00Z");
  const home = okOf(await ai().call("get_home_context"), GetHomeContextOutput);
  return home.due.map((item) => item.series);
}

// One test, in order: each day reads what the day before wrote.
it("walks a new lifter's first week with an AI", async () => {
  await dayOne();
  await firstProgram();
  await firstWorkout();
  expect(await nextWeek()).toEqual(["weekly_check_in"]);
});
