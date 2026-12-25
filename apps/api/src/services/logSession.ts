// Saving and deleting workouts. A session arrives whole, with ids the phone
// made, and is stored over what is there unless another phone changed it since.
import { and, eq, inArray, ne, sql } from "drizzle-orm";
import type { SessionID } from "@topset/schema/ids.ts";
import type { Session } from "@topset/schema/log.ts";
import type { Transaction } from "../db/client.ts";
import { sessionExercises, sessions, sets } from "../db/sessions.ts";
import type { Caller, Deps } from "./caller.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { writeSession } from "./writeSession.ts";

/** The stored revision a change was made on: a number, "none" when it isn't stored yet, "any" to replace whatever is. */
export type BaseRev = number | "none" | "any";

interface Save {
  readonly session: Session;
  readonly base: BaseRev;
}

/** Stored under `rev`, or `stale`: another phone changed the workout since the base, and nothing was written. */
export type Saved = { readonly rev: number } | { readonly stale: true };

/**
 * True when the stored workout is not the one the change was made on. Locks
 * the row, so of two phones saving at once the second sees the first's
 * revision. A deleted workout is never stale: saving it brings it back.
 */
async function changedSince(tx: Transaction, caller: Caller, { session, base }: Save): Promise<boolean> {
  if (base === "any") {
    return false;
  }
  const [stored] = await tx
    .select({ rev: sessions.rev, deletedAt: sessions.deletedAt })
    .from(sessions)
    .where(and(eq(sessions.athleteId, caller.athleteId), eq(sessions.id, session.id)))
    .for("update");
  return stored?.deletedAt === null && stored.rev !== base;
}

/**
 * Creates or replaces one of the caller's sessions with everything in it, and
 * restores it if it was deleted, unless it changed since `base`. The payload's
 * meta fields are ignored; the server owns them.
 */
export async function saveSessionOn(deps: Deps, caller: Caller, save: Save): Promise<Saved | Failure> {
  const { session } = save;
  const now = deps.now();
  return deps.db.transaction(async (tx) => {
    if (await changedSince(tx, caller, save)) {
      return { stale: true };
    }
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
    return { rev: await writeSession({ tx, caller, now }, session) };
  });
}

/** `saveSessionOn` over whatever is stored: null once saved, else why not. */
export async function saveSession(deps: Deps, caller: Caller, session: Session): Promise<Failure | null> {
  const saved = await saveSessionOn(deps, caller, { session, base: "any" });
  return "error" in saved ? saved : null;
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
