// Reading workouts: sessions in a window with their exercises and sets, in
// three queries however many sessions there are (no row-by-row loading).
import { and, asc, desc, eq, gte, inArray, isNull, lt, lte, ne } from "drizzle-orm";
import type { SessionID } from "@topset/schema/ids.ts";
import type { LoggedSet, Session, SessionExercise } from "@topset/schema/log.ts";
import { sessionExercises, sessions, sets } from "../db/sessions.ts";
import type { Caller, Deps } from "./caller.ts";
import { exerciseById } from "./catalog.ts";
import { measuredSet } from "./setMeasures.ts";
import { instantOrNull, metaOf } from "./rows.ts";

type SessionRow = typeof sessions.$inferSelect;
type ExerciseRow = typeof sessionExercises.$inferSelect;
type SetRow = typeof sets.$inferSelect;

export interface DateWindow {
  /** Local dates, inclusive. */
  readonly from: string;
  readonly to: string;
}

function toSet(row: SetRow): LoggedSet {
  return {
    id: row.id,
    ...metaOf(row),
    position: row.position,
    type: row.type,
    amrap: row.amrap,
    load_lb: row.loadLb,
    reps: row.reps,
    side: row.side,
    duration_s: row.durationS,
    distance_m: row.distanceM,
    rpe: row.rpe,
    completed_at: row.completedAt.toISOString(),
    logged_via: row.loggedVia,
    planned: row.planned,
    edit_count: row.editCount,
  };
}

function toExercise(row: ExerciseRow, setRows: readonly SetRow[]): SessionExercise {
  return {
    id: row.id,
    ...metaOf(row),
    exercise_id: row.exerciseId,
    slot_key: row.slotKey,
    position: row.position,
    superset: row.superset,
    prescribed: row.prescribed,
    note: row.note,
    run: row.run,
    sets: setRows
      .filter((set) => set.sessionExerciseId === row.id)
      .map((set) => measuredSet(toSet(set), exerciseById(row.exerciseId)?.tracking ?? null)),
  };
}

function toSession(row: SessionRow, children: { exercises: readonly ExerciseRow[]; sets: readonly SetRow[] }): Session {
  return {
    id: row.id,
    ...metaOf(row),
    name: row.name,
    program_id: row.programId,
    version_id: row.versionId,
    day_key: row.dayKey,
    week: row.week,
    status: row.status,
    local_date: row.localDate,
    tz: row.tz,
    started_at: instantOrNull(row.startedAt),
    ended_at: instantOrNull(row.endedAt),
    paused_s: row.pausedS,
    source: row.source,
    adjustment_id: row.adjustmentId,
    readiness: row.readiness,
    bodyweight_lb: row.bodyweightLb,
    note: row.note,
    health_workout_id: row.healthWorkoutId,
    exercises: children.exercises
      .filter((exercise) => exercise.sessionId === row.id)
      .map((exercise) => toExercise(exercise, children.sets)),
  };
}

export async function withChildren(deps: Deps, caller: Caller, rows: readonly SessionRow[]): Promise<Session[]> {
  if (rows.length === 0) {
    return [];
  }
  const owner = eq(sessionExercises.athleteId, caller.athleteId);
  const exercises = await deps.db
    .select()
    .from(sessionExercises)
    .where(
      and(
        owner,
        inArray(
          sessionExercises.sessionId,
          rows.map((row) => row.id),
        ),
      ),
    )
    .orderBy(asc(sessionExercises.position));
  const setRows =
    exercises.length === 0
      ? []
      : await deps.db
          .select()
          .from(sets)
          .where(
            and(
              eq(sets.athleteId, caller.athleteId),
              inArray(
                sets.sessionExerciseId,
                exercises.map((e) => e.id),
              ),
            ),
          )
          .orderBy(asc(sets.position));
  return rows.map((row) => toSession(row, { exercises, sets: setRows }));
}

/** Sessions in the window, newest first. Discarded and deleted sessions are left out. */
export async function listSessions(deps: Deps, caller: Caller, window: DateWindow): Promise<Session[]> {
  const rows = await deps.db
    .select()
    .from(sessions)
    .where(
      and(
        eq(sessions.athleteId, caller.athleteId),
        gte(sessions.localDate, window.from),
        lte(sessions.localDate, window.to),
        isNull(sessions.deletedAt),
      ),
    )
    .orderBy(desc(sessions.localDate), desc(sessions.startedAt));
  return withChildren(
    deps,
    caller,
    rows.filter((row) => row.status !== "discarded"),
  );
}

/** The local date of the newest workout before `before`, or null when there is none. */
export async function earlierSessionDate(deps: Deps, caller: Caller, before: string): Promise<string | null> {
  const [row] = await deps.db
    .select({ localDate: sessions.localDate })
    .from(sessions)
    .where(
      and(
        eq(sessions.athleteId, caller.athleteId),
        lt(sessions.localDate, before),
        isNull(sessions.deletedAt),
        ne(sessions.status, "discarded"),
      ),
    )
    .orderBy(desc(sessions.localDate))
    .limit(1);
  return row?.localDate ?? null;
}

export async function getSession(deps: Deps, caller: Caller, id: SessionID): Promise<Session | null> {
  const rows = await deps.db
    .select()
    .from(sessions)
    .where(and(eq(sessions.athleteId, caller.athleteId), eq(sessions.id, id), isNull(sessions.deletedAt)));
  const [session] = await withChildren(deps, caller, rows);
  return session ?? null;
}
