// The rows of one workout. The owner columns come from the caller, never from
// the payload, so a session sent with someone else's ids is still the caller's.
import { and, eq, sql } from "drizzle-orm";
import type { SessionID } from "@topset/schema/ids.ts";
import type { LoggedSet, Session, SessionExercise } from "@topset/schema/log.ts";
import { sessionExercises, sessions, sets } from "../db/sessions.ts";
import { dateOrNull, writeMeta } from "./rows.ts";
import type { Write } from "./writes.ts";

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
    circuit: exercise.circuit ?? null,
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
    loadInDoubt: set.load_in_doubt,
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
 * replace and restore. Returns the revision it is stored under. The statements are sent together: a transaction has one
 * connection, which runs them in this order, and a failed one rolls back all.
 */
export async function writeSession({ tx, caller, now }: Write, session: Session): Promise<number> {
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
    })
    .returning({ rev: sessions.rev });
  const oldSets = sql`delete from ${sets} using ${sessionExercises}
        where ${sets.athleteId} = ${caller.athleteId} and ${sessionExercises.athleteId} = ${caller.athleteId}
        and ${sets.sessionExerciseId} = ${sessionExercises.id} and ${sessionExercises.sessionId} = ${session.id}`;
  const oldExercises = tx
    .delete(sessionExercises)
    .where(and(eq(sessionExercises.athleteId, caller.athleteId), eq(sessionExercises.sessionId, session.id)));
  const [[saved]] = await Promise.all([
    savedSession,
    tx.execute(oldSets),
    oldExercises,
    ...(exerciseRows.length > 0 ? [tx.insert(sessionExercises).values(exerciseRows)] : []),
    ...(setRows.length > 0 ? [tx.insert(sets).values(setRows)] : []),
  ]);
  if (saved === undefined) {
    throw new Error("an upsert returns the row it wrote");
  }
  return saved.rev;
}
