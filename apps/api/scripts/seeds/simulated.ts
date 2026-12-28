// A simulated lifter's year as the phone would sync it: each training day's
// lifts become one finished workout, warm-ups first, a set every three minutes.
import type { AthleteID } from "@topset/schema/ids.ts";
import { ExerciseID, SessionExerciseID, SessionID, SetID } from "@topset/schema/ids.ts";
import type { LoggedSet, Session, SessionExercise } from "@topset/schema/log.ts";
import { Rpe } from "@topset/schema/primitives.ts";
import type { LiftLog } from "@topset/training/test/simSession.ts";
import type { SetInput } from "@topset/training/types.ts";
import type { Year } from "@topset/training/test/simYear.ts";
import { SEED_ACTOR } from "./build.ts";
import type { IdMaker } from "./build.ts";

function meta(athlete: AthleteID, at: string) {
  return {
    athlete_id: athlete,
    created_at: at,
    created_by: SEED_ACTOR,
    updated_at: at,
    updated_by: SEED_ACTOR,
    rev: 0,
    deleted_at: null,
  };
}

/** One logged set, ticked at `line.at`. */
function loggedSet(set: SetInput, line: { athlete: AthleteID; position: number; at: string }, id: IdMaker): LoggedSet {
  return {
    id: id("set", SetID),
    ...meta(line.athlete, line.at),
    position: line.position,
    type: set.type,
    amrap: false,
    load_lb: set.load_lb,
    load_in_doubt: false,
    reps: set.reps,
    side: null,
    duration_s: null,
    distance_m: null,
    rpe: set.rpe === null ? null : Rpe.parse(set.rpe),
    completed_at: line.at,
    logged_via: "row",
    planned: null,
    edit_count: 0,
  };
}

/** One lift's warm-ups and working sets as the phone sends them, a set every three minutes. */
function exerciseOf(log: LiftLog, at: { athlete: AthleteID; position: number; clock: () => string }, id: IdMaker) {
  const warmups = log.warmups.map((set) => ({
    type: "warmup" as const,
    load_lb: set.load_lb,
    reps: set.reps,
    rpe: null,
  }));
  const lines = [...warmups, ...log.sets];
  const sets = lines.map((set, index) =>
    loggedSet(set, { athlete: at.athlete, position: index + 1, at: at.clock() }, id),
  );
  const exercise: SessionExercise = {
    id: id("sex", SessionExerciseID),
    ...meta(at.athlete, sets[0]?.completed_at ?? at.clock()),
    exercise_id: ExerciseID.parse(log.lift),
    slot_key: null,
    position: at.position,
    superset: null,
    prescribed: null,
    note: null,
    run: null,
    sets,
  };
  return exercise;
}

/** A day's lifts as one finished workout, started at 6 pm Chicago time. */
export function sessionOf(athlete: AthleteID, logs: readonly LiftLog[], id: IdMaker): Session {
  const date = logs[0]?.date ?? "";
  const start = Date.parse(`${date}T00:00:00Z`) + 24 * 3_600_000;
  let minutes = 0;
  const clock = () => new Date(start + (minutes += 3) * 60_000).toISOString();
  const exercises = logs.map((log, index) => exerciseOf(log, { athlete, position: index + 1, clock }, id));
  return {
    id: id("ses", SessionID),
    ...meta(athlete, new Date(start).toISOString()),
    name: logs.some((log) => log.deload) ? "Deload" : "Workout",
    program_id: null,
    version_id: null,
    day_key: null,
    week: null,
    status: "completed",
    local_date: date,
    tz: "America/Chicago",
    started_at: new Date(start).toISOString(),
    ended_at: new Date(start + (minutes + 5) * 60_000).toISOString(),
    paused_s: 0,
    source: "app",
    adjustment_id: null,
    readiness: null,
    bodyweight_lb: null,
    note: null,
    health_workout_id: null,
    exercises,
  };
}

/** The year's workouts, one per training day, in order. */
export function workouts(year: Year): LiftLog[][] {
  const byDate = new Map<string, LiftLog[]>();
  for (const log of year.logs) {
    byDate.set(log.date, [...(byDate.get(log.date) ?? []), log]);
  }
  return [...byDate.entries()].toSorted(([a], [b]) => a.localeCompare(b)).map(([, logs]) => logs);
}
