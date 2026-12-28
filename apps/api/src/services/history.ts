// The lifter's completed sessions as packages/training reads them, from one
// query over sets, their exercise and session. Every progress figure (PRs,
// trends, flags, summaries) is computed from this by liftHistory.
import type { AthleteID } from "@topset/schema/ids.ts";
import { liftHistory } from "@topset/training/exposures.ts";
import type { Exposure, LiftHistory } from "@topset/training/exposures.ts";
import type { PrKind } from "@topset/training/prs.ts";
import { countedSets } from "@topset/training/loadInDoubt.ts";
import type { LoggedLoad } from "@topset/training/loadInDoubt.ts";
import type { SetInput } from "@topset/training/types.ts";
import type { Caller, Deps } from "./caller.ts";
import { trainingCatalog } from "./catalog.ts";
import { historyQuery, toSet } from "./historyQuery.ts";
import type { SessionQuery } from "./historyQuery.ts";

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

/** Groups one query's rows into each lifter's sessions, oldest first. */
function grouped(rows: Awaited<ReturnType<typeof historyQuery>>): Map<AthleteID, FriendSession[]> {
  const byLifter = new Map<AthleteID, MutableSession[]>();
  const bySession = new Map<string, MutableSession>();
  for (const { athleteId, sessionId, exerciseId, slotKey, ...row } of rows) {
    const key = `${athleteId}:${sessionId}`;
    let session = bySession.get(key);
    if (session === undefined) {
      session = {
        id: sessionId,
        local_date: row.localDate,
        status: "completed",
        bodyweight_lb: row.bodyweightLb,
        day_key: row.dayKey,
        imported: row.source === "import",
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
    const logged = row.sets.map(toSet);
    session.exercises.push({
      exercise_id: exerciseId,
      slot_key: slotKey,
      sets: countedSets(logged),
    });
  }
  return byLifter;
}

/**
 * Completed sessions up to and including `to` (and from `from`, when given),
 * oldest first, holding only the given exercises (every exercise when null).
 */
export async function loadSessions(deps: Deps, caller: Caller, query: SessionQuery): Promise<LoggedSession[]> {
  return grouped(await historyQuery(deps.db, { ...query, lifterIds: [caller.athleteId] })).get(caller.athleteId) ?? [];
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
  return grouped(await historyQuery(deps.db, { ...query, lifterIds }));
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
