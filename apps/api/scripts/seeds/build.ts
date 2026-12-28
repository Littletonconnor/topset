// Building blocks for seed scenarios: stable ids, an athlete, and sessions made
// of `load × reps @ RPE` lines. Ids are fixed per scenario, so a reset always
// produces the same rows, and two athletes seeded alike share ids on purpose.
import type { Actor } from "@topset/schema/attribution.ts";
import { AthleteID, ExerciseID, SessionExerciseID, SessionID, SetID } from "@topset/schema/ids.ts";
import type { ProgramID, VersionID } from "@topset/schema/ids.ts";
import type { LoggedSet, Session, SessionExercise } from "@topset/schema/log.ts";
import type { Rpe } from "@topset/schema/primitives.ts";
import { athletes } from "../../src/db/athletes.ts";
import type { Deps } from "../../src/services/caller.ts";
import { ulid } from "../../src/services/ids.ts";

/** 1 Dec 2026, 00:00 UTC: the time part of every seeded id. */
const SEED_TIME = Date.UTC(2026, 11, 1);
export const SEED_ACTOR: Actor = { kind: "system", connection_id: null, name: "Seed" };

function seededUlid(n: number): string {
  const random = new Uint8Array(10);
  new DataView(random.buffer).setUint32(6, n);
  return ulid(SEED_TIME, random);
}

/** Makes ids in a fixed order: the nth call always returns the same id. */
export function idMaker() {
  let count = 0;
  return <Id>(prefix: string, schema: { readonly parse: (value: unknown) => Id }): Id => {
    count += 1;
    return schema.parse(`${prefix}_${seededUlid(count)}`);
  };
}

export type IdMaker = ReturnType<typeof idMaker>;

export const seededAthleteId = (n: number): AthleteID => AthleteID.parse(`ath_${seededUlid(n)}`);

export async function insertAthlete(deps: Deps, athlete: { id: AthleteID; name: string }): Promise<void> {
  await deps.db.insert(athletes).values({
    id: athlete.id,
    athleteId: athlete.id,
    createdBy: SEED_ACTOR,
    updatedBy: SEED_ACTOR,
    displayName: athlete.name,
    tz: "America/Chicago",
    experience: "intermediate",
    goal: "strength",
    goalNote: "Bench 275 by summer",
    schedule: { days: ["mon", "tue", "thu", "fri"], session_minutes: 75 },
    bodyweightLb: 185,
  });
}

/** One exercise's working sets, each [load_lb, reps, rpe]. */
export type Lift = readonly [exercise: string, sets: readonly (readonly [number, number, Rpe])[]];

export interface SessionPlan {
  readonly athlete: AthleteID;
  readonly program: { readonly id: ProgramID; readonly version: VersionID };
  readonly name: string;
  readonly dayKey: string;
  readonly week: number;
  readonly date: string;
  readonly lifts: readonly Lift[];
}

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

function loggedSet(athlete: AthleteID, line: { at: string; position: number; set: Lift[1][number] }, id: IdMaker) {
  const [load, reps, rpe] = line.set;
  const set: LoggedSet = {
    id: id("set", SetID),
    ...meta(athlete, line.at),
    position: line.position,
    type: "working",
    amrap: false,
    load_lb: load,
    load_in_doubt: false,
    reps,
    side: null,
    duration_s: null,
    distance_m: null,
    rpe,
    completed_at: line.at,
    logged_via: "row",
    planned: null,
    edit_count: 0,
  };
  return set;
}

/** The exercises, with a set logged every three minutes from start. Returns the minutes used. */
function exercisesFor(
  plan: SessionPlan,
  start: number,
  id: IdMaker,
): { exercises: SessionExercise[]; minutes: number } {
  let minutes = 0;
  const at = () => new Date(start + (minutes += 3) * 60_000).toISOString();
  const exercises = plan.lifts.map(([exercise, lines], index) => ({
    id: id("sex", SessionExerciseID),
    ...meta(plan.athlete, new Date(start).toISOString()),
    exercise_id: ExerciseID.parse(exercise),
    slot_key: `${plan.dayKey}.${index + 1}`,
    position: index + 1,
    superset: null,
    prescribed: null,
    note: null,
    run: null,
    sets: lines.map((set, position) => loggedSet(plan.athlete, { at: at(), position: position + 1, set }, id)),
  }));
  return { exercises, minutes };
}

/** A completed session that started at 6 pm Chicago time (midnight UTC the next day). */
export function completedSession(plan: SessionPlan, id: IdMaker): Session {
  const start = Date.parse(`${plan.date}T00:00:00Z`) + 24 * 3_600_000;
  const sessionId = id("ses", SessionID);
  const { exercises, minutes } = exercisesFor(plan, start, id);
  return {
    id: sessionId,
    ...meta(plan.athlete, new Date(start).toISOString()),
    name: plan.name,
    program_id: plan.program.id,
    version_id: plan.program.version,
    day_key: plan.dayKey,
    week: plan.week,
    status: "completed",
    local_date: plan.date,
    tz: "America/Chicago",
    started_at: new Date(start).toISOString(),
    ended_at: new Date(start + (minutes + 5) * 60_000).toISOString(),
    paused_s: 0,
    source: "app",
    adjustment_id: null,
    readiness: null,
    bodyweight_lb: 185,
    note: null,
    health_workout_id: null,
    exercises,
  };
}
