// The server over a simulated lifter's year: the same lifters the training
// package runs through the progression math log every workout through the
// phone's sync, and an AI reads them back every four weeks the way it would
// for a check-in, then saves the check-in. Every read must answer inside its
// contract, in the lifter's unit, with no broken numbers, while a year of
// history piles up behind it.
import { GetAthleteOutput } from "@topset/schema/mcp/readPlan.ts";
import { GetTrainingSummaryOutput } from "@topset/schema/mcp/readSummary.ts";
import { GetExerciseProgressOutput, GetSessionsOutput } from "@topset/schema/mcp/readTraining.ts";
import { GetHomeContextOutput } from "@topset/schema/mcp/writeHome.ts";
import { SaveReportOutput } from "@topset/schema/mcp/writeLog.ts";
import { simulate } from "@topset/training/test/simulation.ts";
import type { Year } from "@topset/training/test/simYear.ts";
import { eq, sql } from "drizzle-orm";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import type { z } from "zod";
import { idMaker, insertAthlete, seededAthleteId } from "../scripts/seeds/build.ts";
import { insertSettingsAndGym } from "../scripts/seeds/setup.ts";
import { sessions } from "../src/db/sessions.ts";
import { settings } from "../src/db/settings.ts";
import { userCaller } from "../src/services/caller.ts";
import type { Deps } from "../src/services/caller.ts";
import { saveSession } from "../src/services/logSession.ts";
import { connectAi, okOf, write } from "./aiConnection.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { mcpAs } from "./mcpClient.ts";
import { sessionOf, workouts } from "../scripts/seeds/simulated.ts";
import { addDays } from "@topset/training/weeks.ts";

/** The seed the training package's own run uses, so the two suites watch the same lifters. */
const SEED = 20_261_215;
/** An AI checks in every four weeks. */
const CHECK_IN_DAYS = 28;
/** The lifts a check-in looks at closely. */
const WATCHED = ["back-squat", "barbell-bench-press", "deadlift"] as const;
/** What a number broken on its way to a string looks like. */
const BROKEN = /NaN|undefined|Infinity|\[object|null (lb|kg)/;

const SIMULATED = simulate(4, SEED).years;
/** One lifter in pounds and one in kilograms, each with a year that a life event interrupts. */
const LIFTERS = (["lb", "kg"] as const).map((unit) => {
  const year = SIMULATED.find((y) => y.persona.unit === unit && y.persona.events.length > 0);
  if (year === undefined) {
    throw new Error(`The simulation has a ${unit} lifter whose year is interrupted`);
  }
  return year;
});

let database: TestDatabase;
let now = new Date("2026-01-01T00:00:00Z");
let deps: Deps;

beforeAll(async () => {
  database = await createTestDatabase();
  deps = { ...database.deps, now: () => now };
});

afterAll(async () => database.drop());

const daysBetween = (from: string, to: string) => (Date.parse(to) - Date.parse(from)) / 86_400_000;

/** An AI connection, with how long each of its reads took in milliseconds. */
type Ai = ReturnType<typeof mcpAs> & { readonly times: number[] };

/** Calls a read, times it, and checks it answers inside its contract with every string whole. */
async function read<S extends z.ZodType>(ai: Ai, call: { tool: string; args?: unknown; unit: string }, schema: S) {
  const started = performance.now();
  const result = await ai.call(call.tool, call.args ?? {});
  ai.times.push(performance.now() - started);
  const output = okOf(result, schema);
  const strings = JSON.stringify(output);
  expect(strings, call.tool).not.toMatch(BROKEN);
  if (call.unit === "kg") {
    expect(strings, `${call.tool} reads in kilograms`).not.toMatch(/\d lb\b/);
  }
  return output;
}

/** A check-in: what the AI reads every four weeks, then the check-in it saves. Returns each watched lift's calibration. */
async function checkIn(ai: Ai, at: { unit: string; today: string }): Promise<Map<string, string>> {
  const { unit } = at;
  const period = { from: addDays(at.today, -28), to: addDays(at.today, -1) };
  // Postgres re-plans from fresh row counts as a real database fills
  // (autovacuum analyzes it); this one fills in seconds, so it is told to.
  // Without it, reads planned for empty tables reach seconds by year end.
  await deps.db.execute(sql`analyze`);
  await read(ai, { tool: "get_home_context", unit }, GetHomeContextOutput);
  await read(ai, { tool: "get_training_summary", args: { period, series: true }, unit }, GetTrainingSummaryOutput);
  const month = await read(
    ai,
    { tool: "get_sessions", args: { period, detail: "sets", limit: 20 }, unit },
    GetSessionsOutput,
  );
  const trained = [...new Set(month.sessions.flatMap((s) => s.exercises.map((e) => e.exercise.id)))].slice(0, 3);
  const progress = await Promise.all(
    WATCHED.map(async (lift) =>
      read(
        ai,
        { tool: "get_exercise_progress", args: { exercise_id: lift, weeks: 52 }, unit },
        GetExerciseProgressOutput,
      ),
    ),
  );
  const states = new Map<string, string>();
  for (const [index, lift] of WATCHED.entries()) {
    const answer = progress[index];
    expect(answer?.sessions_total, lift).toBeGreaterThan(0);
    states.set(lift, answer?.calibration?.state ?? "none");
  }
  if (trained.length === 0) {
    return states;
  }
  okOf(
    await ai.call("save_report", {
      kind: "weekly",
      headline: "Four more weeks logged",
      period,
      lifts: trained.map((exercise_id) => ({ exercise_id, comment: "Steady over the month." })),
      next: "Same plan next week.",
      ...write("Monthly check-in"),
    }),
    SaveReportOutput,
  );
  return states;
}

/** Logs the lifter's year through sync, checking in every four weeks. */
async function liveYear(
  year: Year,
  n: number,
): Promise<{ saved: number; calibration: Map<string, string>; p95: number }> {
  const athlete = seededAthleteId(n);
  const id = idMaker();
  await insertAthlete(deps, { id: athlete, name: `Lifter ${n}` });
  await insertSettingsAndGym(deps, athlete, id);
  await deps.db.update(settings).set({ units: year.persona.unit }).where(eq(settings.athleteId, athlete));
  const ai: Ai = { ...mcpAs(deps, await connectAi(deps, athlete)), times: [] };
  const unit = year.persona.unit;
  await read(ai, { tool: "get_athlete", unit }, GetAthleteOutput);
  const days = workouts(year);
  // One workout after another, as the phone syncs them, with a check-in once four weeks have passed.
  await days.reduce<Promise<string>>(
    async (previous, logs) => {
      const lastCheckIn = await previous;
      const date = logs[0]?.date ?? "";
      now = new Date(Date.parse(`${date}T00:00:00Z`) + 26 * 3_600_000);
      await saveSession(deps, userCaller(athlete), sessionOf(athlete, logs, id));
      if (daysBetween(lastCheckIn, date) < CHECK_IN_DAYS) {
        return lastCheckIn;
      }
      await checkIn(ai, { unit, today: date });
      return date;
    },
    Promise.resolve(days[0]?.[0]?.date ?? ""),
  );
  const saved = (
    await database.deps.db.select({ id: sessions.id }).from(sessions).where(eq(sessions.athleteId, athlete))
  ).length;
  // The day after the last workout, at noon in Chicago.
  const dayAfter = addDays(days.at(-1)?.[0]?.date ?? "", 1);
  now = new Date(`${dayAfter}T18:00:00Z`);
  const calibration = await checkIn(ai, { unit, today: dayAfter });
  const sorted = ai.times.toSorted((a, b) => a - b);
  return { saved, calibration, p95: sorted[Math.floor(sorted.length * 0.95)] ?? 0 };
}

/** Where the phone's math left each watched lift on the last day it was trained. */
function phoneStates(year: Year): Map<string, string> {
  const states = new Map<string, string>();
  for (const log of year.logs) {
    if ((WATCHED as readonly string[]).includes(log.lift)) {
      states.set(log.lift, log.state);
    }
  }
  return states;
}

describe("a simulated year through the server", () => {
  for (const [index, year] of LIFTERS.entries()) {
    it(`keeps every read whole for ${year.persona.id} (${year.persona.unit})`, { timeout: 240_000 }, async () => {
      const { saved, calibration, p95 } = await liveYear(year, 40 + index);
      // MCP reads stay inside their budget with a year of history behind them.
      expect(p95).toBeLessThanOrEqual(300);
      expect(saved).toBe(workouts(year).length);
      expect(saved).toBeGreaterThan(50);
      // A lift the phone has found the weight of, the AI reads as found too.
      expect([...phoneStates(year).values()]).toContain("calibrated");
      const found = [...phoneStates(year)].filter(([, state]) => state === "calibrated").map(([lift]) => lift);
      expect(found.map((lift) => calibration.get(lift))).toEqual(found.map(() => "calibrated"));
    });
  }
});
