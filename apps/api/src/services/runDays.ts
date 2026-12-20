// Each lifter's run distance by day, in one grouped query, for clubs: only
// Outdoor and Treadmill Run working sets, never a lift, so a club of 30 reads
// a year of running without loading anyone's training history.
import { and, eq, gte, inArray, isNull, lte, ne, sql } from "drizzle-orm";
import { CatalogExerciseID } from "@topset/schema/ids.ts";
import type { AthleteID } from "@topset/schema/ids.ts";
import type { RunDay } from "@topset/training/milesScore.ts";
import { RUN_EXERCISES } from "@topset/training/runRecords.ts";
import { sessionExercises, sessions, sets } from "../db/sessions.ts";
import type { Caller, Deps } from "./caller.ts";

const RUNS = RUN_EXERCISES.map((id) => CatalogExerciseID.parse(id));

/** A day's runs with their moving time, for a club member's month. */
export type TimedRunDay = RunDay & { readonly seconds: number | null };

/** Runs from `from` to `to` for the caller and each lifter given, by local day. Callers pass only lifters the reader may see. */
export async function runDaysOf(
  deps: Deps,
  caller: Caller,
  query: { ids: readonly AthleteID[]; from: string; to: string },
): Promise<Map<AthleteID, TimedRunDay[]>> {
  const byLifter = new Map<AthleteID, TimedRunDay[]>();
  const ids = [...new Set([caller.athleteId, ...query.ids])];
  const metres = sql<number>`sum(${sets.distanceM})`.mapWith(Number);
  const seconds = sql<number | null>`sum(${sets.durationS})`.mapWith((value: unknown) =>
    value === null ? null : Number(value),
  );
  const rows = await deps.db
    .select({ athleteId: sessions.athleteId, localDate: sessions.localDate, metres, seconds })
    .from(sets)
    .innerJoin(
      sessionExercises,
      and(eq(sessionExercises.athleteId, sets.athleteId), eq(sessionExercises.id, sets.sessionExerciseId)),
    )
    .innerJoin(sessions, and(eq(sessions.athleteId, sets.athleteId), eq(sessions.id, sessionExercises.sessionId)))
    .where(
      and(
        inArray(sessions.athleteId, ids),
        eq(sessions.status, "completed"),
        ne(sessions.source, "import"),
        isNull(sessions.deletedAt),
        isNull(sessionExercises.deletedAt),
        isNull(sets.deletedAt),
        ne(sets.type, "warmup"),
        gte(sessions.localDate, query.from),
        lte(sessions.localDate, query.to),
        inArray(sessionExercises.exerciseId, RUNS),
      ),
    )
    .groupBy(sessions.athleteId, sessions.localDate);
  for (const row of rows) {
    if (row.metres > 0) {
      byLifter.set(row.athleteId, [
        ...(byLifter.get(row.athleteId) ?? []),
        { local_date: row.localDate, metres: row.metres, seconds: row.seconds },
      ]);
    }
  }
  return byLifter;
}
