// The lifter's completed sessions as packages/training reads them, from one
// query over sets, their exercise and session. Every progress figure (PRs,
// trends, flags, summaries) is computed from this by liftHistory.
import { and, asc, eq, gte, inArray, isNull, lte } from "drizzle-orm";
import type { AthleteID, ExerciseID } from "@topset/schema/ids.ts";
import { liftHistory } from "@topset/training/exposures.ts";
import type { Exposure, LiftHistory } from "@topset/training/exposures.ts";
import type { PrKind } from "@topset/training/prs.ts";
import { countedSets } from "@topset/training/loadInDoubt.ts";
import type { LoggedLoad } from "@topset/training/loadInDoubt.ts";
import type { SetInput } from "@topset/training/types.ts";
import { sessionExercises, sessions, sets } from "../db/sessions.ts";
import type { Caller, Deps } from "./caller.ts";
import { trainingCatalog } from "./catalog.ts";

interface MutableSession {
  id: string;
  local_date: string;
  status: "completed";
  bodyweight_lb: number | null;
  day_key: string | null;
  imported: boolean;
  exercises: { exercise_id: string; slot_key: string | null; sets: LoggedLoad[] }[];
}

/** A session as the math reads it (a SessionInput), plus each exercise's slot for progression. */
export interface LoggedSession {
  readonly id: string;
  readonly local_date: string;
  readonly status: "completed";
  readonly bodyweight_lb: number | null;
  readonly day_key: string | null;
  readonly exercises: readonly {
    readonly exercise_id: string;
    readonly slot_key: string | null;
    readonly sets: readonly SetInput[];
  }[];
}

/** A session as friends' pages read it: an imported one never scores in a challenge. */
export interface FriendSession extends LoggedSession {
  readonly imported: boolean;
}

interface SessionQuery {
  readonly exerciseIds: readonly ExerciseID[] | null;
  readonly to: string;
  readonly from?: string;
}

/** Each lifter's rows: the caller's, and the friends' the caller may read once checked. */
async function rowsFor(deps: Deps, query: SessionQuery & { readonly lifterIds: readonly AthleteID[] }) {
  return (
    deps.db
      .select({
        athleteId: sets.athleteId,
        sessionId: sessions.id,
        localDate: sessions.localDate,
        bodyweightLb: sessions.bodyweightLb,
        dayKey: sessions.dayKey,
        source: sessions.source,
        entryId: sessionExercises.id,
        exerciseId: sessionExercises.exerciseId,
        slotKey: sessionExercises.slotKey,
        type: sets.type,
        amrap: sets.amrap,
        load_lb: sets.loadLb,
        load_in_doubt: sets.loadInDoubt,
        reps: sets.reps,
        rpe: sets.rpe,
        side: sets.side,
        duration_s: sets.durationS,
        distance_m: sets.distanceM,
      })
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
      // Not by lifter: grouped() splits lifters itself, and sorting thousands of rows by an id doubles the read.
      .orderBy(asc(sessions.localDate), asc(sessions.startedAt), asc(sessionExercises.position), asc(sets.position))
  );
}

/** Groups one query's rows into each lifter's sessions, oldest first. */
function grouped(rows: Awaited<ReturnType<typeof rowsFor>>): Map<AthleteID, FriendSession[]> {
  const byLifter = new Map<AthleteID, MutableSession[]>();
  const bySession = new Map<string, MutableSession>();
  const entries = new Map<string, MutableSession["exercises"][number]>();
  const doubted = new Set<MutableSession["exercises"][number]>();
  for (const { athleteId, sessionId, localDate, bodyweightLb, dayKey, source, ...row } of rows) {
    const { entryId, exerciseId, slotKey, ...set } = row;
    const key = `${athleteId}:${sessionId}`;
    let session = bySession.get(key);
    if (session === undefined) {
      session = {
        id: sessionId,
        local_date: localDate,
        status: "completed",
        bodyweight_lb: bodyweightLb,
        day_key: dayKey,
        imported: source === "import",
        exercises: [],
      };
      bySession.set(key, session);
      const own = byLifter.get(athleteId);
      if (own === undefined) {
        byLifter.set(athleteId, [session]);
      } else {
        own.push(session);
      }
    }
    let entry = entries.get(`${athleteId}:${entryId}`);
    if (entry === undefined) {
      entry = { exercise_id: exerciseId, slot_key: slotKey, sets: [] };
      entries.set(`${athleteId}:${entryId}`, entry);
      session.exercises.push(entry);
    }
    entry.sets.push(set);
    if (set.load_in_doubt) {
      doubted.add(entry);
    }
  }
  for (const entry of doubted) {
    entry.sets = countedSets(entry.sets);
  }
  return byLifter;
}

/**
 * Completed sessions up to and including `to` (and from `from`, when given),
 * oldest first, holding only the given exercises (every exercise when null).
 */
export async function loadSessions(deps: Deps, caller: Caller, query: SessionQuery): Promise<LoggedSession[]> {
  return grouped(await rowsFor(deps, { ...query, lifterIds: [caller.athleteId] })).get(caller.athleteId) ?? [];
}

/**
 * The same for lifters already checked to be the caller's friends, and for the
 * caller too unless `own` is false, in one query, by lifter.
 */
export async function loadFriendSessions(
  deps: Deps,
  caller: Caller,
  query: SessionQuery & { readonly friendIds: readonly AthleteID[]; readonly own: boolean },
): Promise<Map<AthleteID, FriendSession[]>> {
  const lifterIds = [...(query.own ? [caller.athleteId] : []), ...query.friendIds];
  return grouped(await rowsFor(deps, { ...query, lifterIds }));
}

/** Each lift's exposures, oldest first, with PRs, from packages/training. */
export const historyOf = (loaded: readonly LoggedSession[]): LiftHistory => liftHistory(loaded, trainingCatalog());

/**
 * Each session's own lifts by session id, in the order they were done.
 * liftHistory keeps one exposure per session and lift, in loadSessions' order,
 * so the nth session holding a lift is that lift's nth exposure.
 */
export function liftsBySession(loaded: readonly LoggedSession[], history: LiftHistory): Map<string, Exposure[]> {
  const seen = new Map<string, number>();
  const lifts = new Map<string, Exposure[]>();
  for (const session of loaded) {
    const own: Exposure[] = [];
    for (const exerciseId of new Set(session.exercises.map((entry) => entry.exercise_id))) {
      const index = seen.get(exerciseId) ?? 0;
      const exposure = history.get(exerciseId)?.[index];
      if (exposure === undefined) {
        continue;
      }
      seen.set(exerciseId, index + 1);
      own.push(exposure);
    }
    lifts.set(session.id, own);
  }
  return lifts;
}

/** The PR kinds each session set on each lift, keyed `${sessionId}:${exerciseId}`. */
export function prsBySession(loaded: readonly LoggedSession[], history: LiftHistory): Map<string, PrKind[]> {
  return new Map(
    [...liftsBySession(loaded, history)].flatMap(([sessionId, lifts]) =>
      lifts.map((lift): [string, PrKind[]] => [`${sessionId}:${lift.exercise_id}`, lift.prs.map((hit) => hit.kind)]),
    ),
  );
}
