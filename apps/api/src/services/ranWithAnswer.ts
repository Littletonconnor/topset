// Answering a friend's Ran with ask. No leaves the
// friend's run as it is. Yes links the caller's own run that started within
// 30 minutes, or adds one to their log: the same distance and time, a plain
// run with no heart rate or splits.
import { and, eq } from "drizzle-orm";
import { SessionExerciseID, SessionID, SetID } from "@topset/schema/ids.ts";
import type { RanWithID } from "@topset/schema/ids.ts";
import type { Session } from "@topset/schema/log.ts";
import { ranWith } from "../db/ranWith.ts";
import type { Caller, Deps } from "./caller.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { areFriends } from "./friendships.ts";
import { newId } from "./ids.ts";
import { saveSession } from "./logSession.ts";
import { runTotals, runsNear } from "./ranWithRuns.ts";
import type { RunTotals } from "./ranWithRuns.ts";

const noAsk = (): Failure =>
  failure("not_found", { message: "That ask is gone.", fix: "Pull to refresh your runs together." });

/** The friend's run as a new run in the caller's log, with the same distance and time. */
function copyOf(caller: Caller, run: RunTotals, now: Date): Session {
  const meta = {
    athlete_id: caller.athleteId,
    created_at: now.toISOString(),
    created_by: caller.actor,
    updated_at: now.toISOString(),
    updated_by: caller.actor,
    rev: 0,
    deleted_at: null,
  };
  const at = (run.endedAt ?? run.startedAt ?? now).toISOString();
  const set = {
    ...meta,
    id: newId("set", SetID),
    position: 1,
    type: "working" as const,
    amrap: false,
    load_lb: null,
    load_in_doubt: false,
    reps: null,
    side: null,
    duration_s: run.seconds === null ? null : Math.max(1, Math.round(run.seconds)),
    distance_m: run.metres,
    rpe: null,
    completed_at: at,
    logged_via: "row" as const,
    planned: null,
    edit_count: 0,
  };
  const exercise = { ...meta, id: newId("sex", SessionExerciseID), slot_key: null, position: 1, superset: null };
  return {
    ...meta,
    id: newId("ses", SessionID),
    name: run.name,
    program_id: null,
    version_id: null,
    day_key: null,
    week: null,
    status: "completed",
    local_date: run.localDate,
    tz: run.tz,
    started_at: run.startedAt?.toISOString() ?? null,
    ended_at: run.endedAt?.toISOString() ?? null,
    paused_s: 0,
    source: "app",
    adjustment_id: null,
    readiness: null,
    bodyweight_lb: null,
    note: null,
    health_workout_id: null,
    exercises: [{ ...exercise, exercise_id: run.exerciseId, prescribed: null, note: null, sets: [set], run: null }],
  };
}

/** Says yes or no to a friend's ask. Answering again changes nothing. */
export async function answerRanWith(
  deps: Deps,
  caller: Caller,
  answer: { id: RanWithID; yes: boolean },
): Promise<Failure | null> {
  const [row] = await deps.db
    .select()
    .from(ranWith)
    .where(and(eq(ranWith.id, answer.id), eq(ranWith.friendId, caller.athleteId)));
  if (row === undefined || !(await areFriends(deps, caller, row.athleteId))) {
    return noAsk();
  }
  if (row.state !== "asked") {
    return null;
  }
  if (!answer.yes) {
    await deps.db.update(ranWith).set({ state: "no", updatedAt: deps.now() }).where(eq(ranWith.id, row.id));
    return null;
  }
  const [run] = await runTotals(deps, caller, { athleteIds: [row.athleteId], sessionIds: [row.sessionId] });
  if (run === undefined) {
    return noAsk();
  }
  const [match] = await runsNear(deps, caller, { athleteIds: [caller.athleteId], run });
  let friendSessionId = match?.sessionId;
  if (friendSessionId === undefined) {
    const copy = copyOf(caller, run, deps.now());
    const refused = await saveSession(deps, caller, copy);
    if (refused !== null) {
      return refused;
    }
    friendSessionId = copy.id;
  }
  await deps.db
    .update(ranWith)
    .set({ state: "yes", friendSessionId, updatedAt: deps.now() })
    .where(eq(ranWith.id, row.id));
  return null;
}
