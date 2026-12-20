// The runs Ran with reads (RFC 0030, part 10): each run's distance, time and
// start, and a lifter's own run that started within 30 minutes of another.
// Only Outdoor and Treadmill Run working sets, in one query per call.
import { and, eq, gte, inArray, isNull, lte, ne } from "drizzle-orm";
import { CatalogExerciseID } from "@topset/schema/ids.ts";
import type { AthleteID, ExerciseID, SessionID } from "@topset/schema/ids.ts";
import { RUN_EXERCISES } from "@topset/training/runRecords.ts";
import { sessionExercises, sessions, sets } from "../db/sessions.ts";
import type { Caller, Deps } from "./caller.ts";

const RUNS = RUN_EXERCISES.map((id) => CatalogExerciseID.parse(id));
/** How far apart two runs may start and still be one run together. */
export const TOGETHER_MS = 30 * 60_000;

export interface RunTotals {
  readonly athleteId: AthleteID;
  readonly sessionId: SessionID;
  readonly exerciseId: ExerciseID;
  readonly name: string;
  readonly localDate: string;
  readonly tz: string;
  readonly startedAt: Date | null;
  readonly endedAt: Date | null;
  readonly metres: number;
  /** Null when no set has a time. */
  readonly seconds: number | null;
}

interface RunQuery {
  readonly athleteIds: readonly AthleteID[];
  readonly sessionIds?: readonly SessionID[];
  readonly near?: Date;
}

/** Only sessions named, and only runs started within 30 minutes of `near`, when given. */
function narrowed(query: RunQuery) {
  const { sessionIds, near } = query;
  return and(
    sessionIds === undefined ? undefined : inArray(sessions.id, [...sessionIds]),
    near === undefined ? undefined : gte(sessions.startedAt, new Date(near.getTime() - TOGETHER_MS)),
    near === undefined ? undefined : lte(sessions.startedAt, new Date(near.getTime() + TOGETHER_MS)),
  );
}

type SetRow = Omit<RunTotals, "metres" | "seconds"> & { metres: number | null; seconds: number | null };

/** One total per session: distance summed, time summed where any set has one. */
function summed(rows: readonly SetRow[]): RunTotals[] {
  const bySession = new Map<string, RunTotals>();
  for (const row of rows) {
    const key = `${row.athleteId}:${row.sessionId}`;
    const before = bySession.get(key);
    const seconds = row.seconds === null ? (before?.seconds ?? null) : (before?.seconds ?? 0) + row.seconds;
    bySession.set(key, { ...row, metres: (before?.metres ?? 0) + (row.metres ?? 0), seconds });
  }
  return [...bySession.values()].filter((run) => run.metres > 0);
}

/** Each finished run among these sessions of these lifters, summed. Callers pass only the caller and friends. */
export async function runTotals(deps: Deps, caller: Caller, query: RunQuery): Promise<RunTotals[]> {
  const rows = await deps.db
    .select({
      athleteId: sessions.athleteId,
      sessionId: sessions.id,
      exerciseId: sessionExercises.exerciseId,
      name: sessions.name,
      localDate: sessions.localDate,
      tz: sessions.tz,
      startedAt: sessions.startedAt,
      endedAt: sessions.endedAt,
      metres: sets.distanceM,
      seconds: sets.durationS,
    })
    .from(sets)
    .innerJoin(
      sessionExercises,
      and(eq(sessionExercises.athleteId, sets.athleteId), eq(sessionExercises.id, sets.sessionExerciseId)),
    )
    .innerJoin(sessions, and(eq(sessions.athleteId, sets.athleteId), eq(sessions.id, sessionExercises.sessionId)))
    .where(
      and(
        inArray(sessions.athleteId, [...new Set([caller.athleteId, ...query.athleteIds])]),
        narrowed(query),
        eq(sessions.status, "completed"),
        isNull(sessions.deletedAt),
        isNull(sessionExercises.deletedAt),
        isNull(sets.deletedAt),
        ne(sets.type, "warmup"),
        inArray(sessionExercises.exerciseId, RUNS),
      ),
    );
  return summed(rows);
}

/** Which of these lifters' own runs started within 30 minutes of `run`, the nearest first. */
export async function runsNear(
  deps: Deps,
  caller: Caller,
  near: { athleteIds: readonly AthleteID[]; run: RunTotals },
): Promise<RunTotals[]> {
  const { startedAt } = near.run;
  if (startedAt === null) {
    return [];
  }
  const found = await runTotals(deps, caller, { athleteIds: near.athleteIds, near: startedAt });
  const gap = (r: RunTotals) => Math.abs((r.startedAt?.getTime() ?? 0) - startedAt.getTime());
  return found
    .filter((r) => near.athleteIds.includes(r.athleteId) && r.sessionId !== near.run.sessionId)
    .toSorted((a, b) => gap(a) - gap(b));
}
