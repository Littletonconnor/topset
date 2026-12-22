// Writing workouts. A session arrives whole, with ids the phone made, and is
// stored under the caller: the owner columns come from the caller, never from
// the payload, so a session sent with someone else's ids is still the caller's.
import { and, eq, inArray, ne, sql } from "drizzle-orm";
import type { SessionID } from "@topset/schema/ids.ts";
import type { LoggedSet, Session, SessionExercise } from "@topset/schema/log.ts";
import type { Transaction } from "../db/client.ts";
import { sessionExercises, sessions, sets } from "../db/sessions.ts";
import type { Caller, Deps } from "./caller.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import type { Write } from "./writes.ts";
import { dateOrNull, writeMeta } from "./rows.ts";

type Meta = ReturnType<typeof writeMeta>;

function sessionFields(session: Session) {
  return {
    id: session.id,
    name: session.name,
    programId: session.program_id,
    versionId: session.version_id,
    dayKey: session.day_key,
    week: session.week,
    status: session.status,
    localDate: session.local_date,
    tz: session.tz,
    startedAt: dateOrNull(session.started_at),
    endedAt: dateOrNull(session.ended_at),
    pausedS: session.paused_s,
    source: session.source,
    adjustmentId: session.adjustment_id,
    readiness: session.readiness,
    bodyweightLb: session.bodyweight_lb,
    note: session.note,
    healthWorkoutId: session.health_workout_id,
  };
}

function exerciseColumns(exercise: SessionExercise, sessionId: SessionID, meta: Meta) {
  return {
    id: exercise.id,
    ...meta,
    sessionId,
    exerciseId: exercise.exercise_id,
    slotKey: exercise.slot_key,
    position: exercise.position,
    superset: exercise.superset,
    prescribed: exercise.prescribed,
    note: exercise.note,
    run: exercise.run,
  };
}

function setColumns(set: LoggedSet, exercise: SessionExercise, meta: Meta) {
  return {
    id: set.id,
    ...meta,
    sessionExerciseId: exercise.id,
    position: set.position,
    type: set.type,
    amrap: set.amrap,
    loadLb: set.load_lb,
    reps: set.reps,
    side: set.side,
    durationS: set.duration_s,
    distanceM: set.distance_m,
    rpe: set.rpe,
    completedAt: new Date(set.completed_at),
    loggedVia: set.logged_via,
    planned: set.planned,
    editCount: set.edit_count,
  };
}

/**
 * Writes a session and everything in it inside a transaction: insert, or
 * replace and restore. The statements are sent together: a transaction has one
 * connection, which runs them in this order, and a failed one rolls back all.
 */
export async function writeSession({ tx, caller, now }: Write, session: Session): Promise<void> {
  const meta = writeMeta(caller, now);
  const fields = sessionFields(session);
  const exerciseRows = session.exercises.map((exercise) => exerciseColumns(exercise, session.id, meta));
  const setRows = session.exercises.flatMap((exercise) => exercise.sets.map((set) => setColumns(set, exercise, meta)));
  const savedSession = tx
    .insert(sessions)
    .values({ ...fields, ...meta })
    .onConflictDoUpdate({
      target: [sessions.athleteId, sessions.id],
      // Saving a deleted session brings it back: the latest write wins.
      set: {
        ...fields,
        updatedAt: meta.updatedAt,
        updatedBy: meta.updatedBy,
        deletedAt: null,
        rev: sql`${sessions.rev} + 1`,
      },
    });
  const oldSets = sql`delete from ${sets} using ${sessionExercises}
        where ${sets.athleteId} = ${caller.athleteId} and ${sessionExercises.athleteId} = ${caller.athleteId}
        and ${sets.sessionExerciseId} = ${sessionExercises.id} and ${sessionExercises.sessionId} = ${session.id}`;
  const oldExercises = tx
    .delete(sessionExercises)
    .where(and(eq(sessionExercises.athleteId, caller.athleteId), eq(sessionExercises.sessionId, session.id)));
  await Promise.all([
    savedSession,
    tx.execute(oldSets),
    oldExercises,
    ...(exerciseRows.length > 0 ? [tx.insert(sessionExercises).values(exerciseRows)] : []),
    ...(setRows.length > 0 ? [tx.insert(sets).values(setRows)] : []),
  ]);
}

/**
 * Creates or replaces one of the caller's sessions with everything in it, and
 * restores it if it was deleted. The payload's meta fields are ignored; the
 * server owns them.
 */
export async function saveSession(deps: Deps, caller: Caller, session: Session): Promise<Failure | null> {
  const now = deps.now();
  return deps.db.transaction(async (tx) => {
    const taken = await idsTakenElsewhere(tx, caller, session);
    if (taken.length > 0) {
      return failure(
        "not_allowed",
        {
          message: `This session reuses ${taken.length === 1 ? "an id" : "ids"} another session already has.`,
          fix: "Give every exercise and set in a new session ids of its own.",
        },
        { ids: taken },
      );
    }
    await writeSession({ tx, caller, now }, session);
    return null;
  });
}

/**
 * Exercise and set ids in the session that already belong to another of the
 * caller's sessions, or that the payload repeats. Ids are the phone's, and a
 * row's id is unique per athlete, so storing these would fail.
 */
async function idsTakenElsewhere(tx: Transaction, caller: Caller, session: Session): Promise<string[]> {
  const exerciseIds = session.exercises.map((exercise) => exercise.id);
  const setIds = session.exercises.flatMap((exercise) => exercise.sets.map((set) => set.id));
  const groups: readonly (readonly string[])[] = [exerciseIds, setIds];
  const repeated = groups.flatMap((ids) => ids.filter((id, index) => ids.indexOf(id) !== index));
  const [exerciseRows, setRows] = await Promise.all([
    exerciseIds.length === 0
      ? []
      : tx
          .select({ id: sessionExercises.id })
          .from(sessionExercises)
          .where(
            and(
              eq(sessionExercises.athleteId, caller.athleteId),
              inArray(sessionExercises.id, exerciseIds),
              ne(sessionExercises.sessionId, session.id),
            ),
          ),
    setIds.length === 0
      ? []
      : tx
          .select({ id: sets.id })
          .from(sets)
          .innerJoin(
            sessionExercises,
            and(eq(sessionExercises.athleteId, sets.athleteId), eq(sessionExercises.id, sets.sessionExerciseId)),
          )
          .where(
            and(
              eq(sets.athleteId, caller.athleteId),
              inArray(sets.id, setIds),
              ne(sessionExercises.sessionId, session.id),
            ),
          ),
  ]);
  return [...new Set([...repeated, ...exerciseRows.map((row) => row.id), ...setRows.map((row) => row.id)])];
}

/** Soft-deletes one of the caller's sessions. Returns false when the caller has no such session. */
export async function deleteSession(deps: Deps, caller: Caller, id: SessionID): Promise<boolean> {
  const now = deps.now();
  const deleted = await deps.db
    .update(sessions)
    .set({ deletedAt: now, updatedAt: now, updatedBy: caller.actor, rev: sql`${sessions.rev} + 1` })
    .where(and(eq(sessions.athleteId, caller.athleteId), eq(sessions.id, id)))
    .returning({ id: sessions.id });
  return deleted.length > 0;
}
