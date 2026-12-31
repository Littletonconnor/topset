// What counts as a run's set, for every query that reads other lifters' runs beside the caller's: a working set of an
// Outdoor or Treadmill Run in a finished workout, with nothing deleted. Who may be read is the query's own to say.
import { and, eq, inArray, isNull, ne } from "drizzle-orm";
import { CatalogExerciseID } from "@topset/schema/ids.ts";
import { RUN_EXERCISES } from "@topset/training/runRecords.ts";
import { sessionExercises, sessions, sets } from "../db/sessions.ts";

const RUNS = RUN_EXERCISES.map((id) => CatalogExerciseID.parse(id));

/** Joins a set to its exercise. */
export const ofItsExercise = and(
  eq(sessionExercises.athleteId, sets.athleteId),
  eq(sessionExercises.id, sets.sessionExerciseId),
);

/** Joins a set to its workout, once it is joined to its exercise. */
export const ofItsSession = and(eq(sessions.athleteId, sets.athleteId), eq(sessions.id, sessionExercises.sessionId));

export const isRunSet = and(
  eq(sessions.status, "completed"),
  ne(sets.type, "warmup"),
  isNull(sessions.deletedAt),
  isNull(sessionExercises.deletedAt),
  isNull(sets.deletedAt),
  inArray(sessionExercises.exerciseId, RUNS),
);
