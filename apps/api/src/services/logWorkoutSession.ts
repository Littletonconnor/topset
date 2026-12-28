// The session log_session writes: built as the app would have logged it, so
// history, PRs and the change log read it like any other workout.
import type { LoggedSet, RunDetail, Session } from "@topset/schema/log.ts";
import { SessionExerciseID, SessionID, SetID } from "@topset/schema/ids.ts";
import type { LogSessionInput } from "@topset/schema/mcp/writeLog.ts";
import type { z } from "zod";
import { newId } from "./ids.ts";
import type { ReadContext } from "./readContext.ts";

type Input = z.infer<typeof LogSessionInput>;
type Cardio = Input["exercises"][number]["cardio"];

/** Heart rate and effort as a tracked ride keeps them; null when the lifter gave neither. */
function runOf(cardio: Cardio): RunDetail | null {
  const { avg_bpm = null, max_bpm = null, effort = null } = cardio ?? {};
  if (avg_bpm === null && max_bpm === null && effort === null) {
    return null;
  }
  return { avg_bpm, max_bpm, elevation_gain_m: null, effort, splits: [] };
}

/** The program day a logged workout counts toward, when it names one planned on its date. */
export interface Planned {
  readonly programId: Session["program_id"];
  readonly versionId: Session["version_id"];
  readonly dayKey: string | null;
  readonly week: number | null;
}

export const UNPLANNED: Planned = { programId: null, versionId: null, dayKey: null, week: null };

/** Row metadata for the built session; writeSession stamps the real author when it writes. */
function draftMeta(context: ReadContext, now: Date) {
  return {
    athlete_id: context.athlete.id,
    created_at: now.toISOString(),
    created_by: { kind: "system", connection_id: null, name: "Topset" },
    updated_at: now.toISOString(),
    updated_by: { kind: "system", connection_id: null, name: "Topset" },
    rev: 0,
    deleted_at: null,
  } as const;
}

function exercisesOf(input: Input, meta: ReturnType<typeof draftMeta>, completedAt: string): Session["exercises"] {
  return input.exercises.map((entry, i) => ({
    id: newId("sex", SessionExerciseID),
    ...meta,
    exercise_id: entry.exercise_id,
    slot_key: null,
    position: i + 1,
    superset: null,
    prescribed: null,
    note: null,
    run: runOf(entry.cardio),
    sets: entry.sets.map((set, j): LoggedSet => ({
      id: newId("set", SetID),
      ...meta,
      position: j + 1,
      type: set.type,
      amrap: false,
      load_lb: set.load_lb ?? null,
      load_in_doubt: false,
      reps: set.reps ?? null,
      side: null,
      duration_s: set.duration_s ?? null,
      distance_m: set.distance_m ?? null,
      rpe: set.rpe ?? null,
      completed_at: completedAt,
      logged_via: "agent",
      planned: null,
      edit_count: 0,
    })),
  }));
}

interface Build {
  readonly context: ReadContext;
  readonly planned: Planned;
  readonly now: Date;
}

/** The session as the app would have logged it, dated at noon on the day it happened. */
export function buildSession(input: Input, { context, planned, now }: Build): Session {
  const start = new Date(`${input.date}T12:00:00Z`);
  const end = input.duration_min === undefined ? null : new Date(start.getTime() + input.duration_min * 60_000);
  const meta = draftMeta(context, now);
  return {
    id: newId("ses", SessionID),
    ...meta,
    name: input.name,
    program_id: planned.programId,
    version_id: planned.versionId,
    day_key: planned.dayKey,
    week: planned.week,
    status: "completed",
    local_date: input.date,
    tz: context.athlete.tz,
    started_at: input.duration_min === undefined ? null : start.toISOString(),
    ended_at: end?.toISOString() ?? null,
    paused_s: 0,
    source: "agent",
    adjustment_id: null,
    readiness: null,
    bodyweight_lb: context.athlete.bodyweight_lb,
    note: input.note ?? null,
    health_workout_id: null,
    exercises: exercisesOf(input, meta, (end ?? start).toISOString()),
  };
}
