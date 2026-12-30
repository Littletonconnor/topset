// Reading workouts: sessions in a window with their exercises and sets, in
// three queries in two trips however many sessions there are (no row-by-row loading).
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
    load_in_doubt: row.loadInDoubt,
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

/** Rows by the row they belong to, in the order read. */
function groupedBy<K, R>(rows: readonly R[], keyOf: (row: R) => K): ReadonlyMap<K, readonly R[]> {
  const groups = new Map<K, R[]>();
  for (const row of rows) {
    const group = groups.get(keyOf(row));
    if (group === undefined) {
      groups.set(keyOf(row), [row]);
    } else {
      group.push(row);
    }
  }
  return groups;
}

interface Children {
  /** Exercise entries by session id. */
  readonly exercises: ReadonlyMap<SessionID, readonly ExerciseRow[]>;
  /** Sets by exercise entry id. */
  readonly sets: ReadonlyMap<ExerciseRow["id"], readonly SetRow[]>;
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
    circuit: row.circuit,
    sets: setRows.map((set) => measuredSet(toSet(set), exerciseById(row.exerciseId)?.tracking ?? null)),
  };
}

function toSession(row: SessionRow, children: Children): Session {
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
    exercises: (children.exercises.get(row.id) ?? []).map((exercise) =>
      toExercise(exercise, children.sets.get(exercise.id) ?? []),
    ),
  };
}

export async function withChildren(deps: Deps, caller: Caller, rows: readonly SessionRow[]): Promise<Session[]> {
  if (rows.length === 0) {
    return [];
  }
  const inSessions = and(
    eq(sessionExercises.athleteId, caller.athleteId),
    inArray(
      sessionExercises.sessionId,
      rows.map((row) => row.id),
    ),
  );
  const entryIds = deps.db.select({ id: sessionExercises.id }).from(sessionExercises).where(inSessions);
  // Side by side: the sets find their entries themselves rather than wait for the first read's ids.
  const [exercises, setRows] = await Promise.all([
    deps.db.select().from(sessionExercises).where(inSessions).orderBy(asc(sessionExercises.position)),
    deps.db
      .select()
      .from(sets)
      .where(and(eq(sets.athleteId, caller.athleteId), inArray(sets.sessionExerciseId, entryIds)))
      .orderBy(asc(sets.position)),
  ]);
  const children = {
    exercises: groupedBy(exercises, (row) => row.sessionId),
    sets: groupedBy(setRows, (row) => row.sessionExerciseId),
  };
  return rows.map((row) => toSession(row, children));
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
