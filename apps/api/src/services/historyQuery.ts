// The one query a lifter's training history is read with, over sets, their
// exercise and session, and the shape its sets arrive in. history.ts groups its rows.
import { and, asc, eq, gte, inArray, isNull, lte, sql } from "drizzle-orm";
import type { AthleteID, ExerciseID } from "@topset/schema/ids.ts";
import type { LoggedLoad } from "@topset/training/loadInDoubt.ts";
import type { Database } from "../db/client.ts";
import { sessionExercises, sessions, sets } from "../db/sessions.ts";

export interface SessionQuery {
  readonly exerciseIds: readonly ExerciseID[] | null;
  readonly to: string;
  readonly from?: string;
}

/** One set, in this order: type, amrap, load, whether it is in doubt, reps, RPE, side, seconds, metres. */
type SetTuple = readonly [
  LoggedLoad["type"],
  boolean,
  number | null,
  boolean,
  number | null,
  number | null,
  "left" | "right" | null,
  number | null,
  number | null,
];

/**
 * An exercise's sets in one value. A set to a row, half a year of a few friends is thousands of rows, and reading them
 * one column at a time held the server's one thread for longer than Postgres took to find them.
 */
const setsOfEntry = sql<
  SetTuple[]
>`json_agg(json_build_array(${sets.type}, ${sets.amrap}, ${sets.loadLb}, ${sets.loadInDoubt},
  ${sets.reps}, ${sets.rpe}, ${sets.side}, ${sets.durationS}, ${sets.distanceM}) order by ${sets.position})`;

export const toSet = ([type, amrap, load, inDoubt, reps, rpe, side, seconds, metres]: SetTuple) => ({
  type,
  amrap,
  load_lb: load,
  load_in_doubt: inDoubt,
  reps,
  rpe,
  side,
  duration_s: seconds,
  distance_m: metres,
});

/**
 * Each lifter's exercises: the caller's, and the friends' the caller may read once checked. Every column here is in the
 * history indexes (db/sessions.ts), so Postgres answers from them and never opens the tables.
 */
export function historyQuery(db: Database, query: SessionQuery & { readonly lifterIds: readonly AthleteID[] }) {
  const entry = {
    athleteId: sessions.athleteId,
    sessionId: sessions.id,
    localDate: sessions.localDate,
    bodyweightLb: sessions.bodyweightLb,
    dayKey: sessions.dayKey,
    source: sessions.source,
    exerciseId: sessionExercises.exerciseId,
    slotKey: sessionExercises.slotKey,
  };
  return (
    db
      .select({ ...entry, sets: setsOfEntry })
      .from(sets)
      .innerJoin(
        sessionExercises,
        and(eq(sessionExercises.athleteId, sets.athleteId), eq(sessionExercises.id, sets.sessionExerciseId)),
      )
      .innerJoin(sessions, and(eq(sessions.athleteId, sets.athleteId), eq(sessions.id, sessionExercises.sessionId)))
      .where(
        and(
          // On sessions, so Postgres starts from its (athlete, date) index rather than testing each set's lifter.
          inArray(sessions.athleteId, [...query.lifterIds]),
          eq(sessions.status, "completed"),
          isNull(sessions.deletedAt),
          isNull(sessionExercises.deletedAt),
          isNull(sets.deletedAt),
          lte(sessions.localDate, query.to),
          query.from === undefined ? undefined : gte(sessions.localDate, query.from),
          query.exerciseIds === null ? undefined : inArray(sessionExercises.exerciseId, [...query.exerciseIds]),
        ),
      )
      .groupBy(...Object.values(entry), sessions.startedAt, sessionExercises.id, sessionExercises.position)
      // Not by lifter: grouped() splits lifters itself.
      .orderBy(asc(sessions.localDate), asc(sessions.startedAt), asc(sessionExercises.position))
  );
}
