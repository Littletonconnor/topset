// The training reads: get_training_summary, get_sessions, get_exercise_progress.
import { z } from "zod";
import { ExerciseID, ProgramID, SessionID } from "../ids.ts";
import { LocalDate, Rpe } from "../primitives.ts";
import { ReadinessBand, SetType } from "../log.ts";
import { Muscle, MuscleGroup } from "../vocab.ts";
import { CompareTo, DateSpan, E1rmChange, ExerciseRef, Period, PrKind, readEnvelope, SetLine } from "./envelope.ts";

export const GetTrainingSummaryInput = z.object({
  period: Period.default("this_week"),
  compare_to: CompareTo.default("prior_period"),
  volume_by: z.enum(["group", "muscle"]).default("group"),
  /** Defaults to true when the connection has health:read. */
  include_recovery: z.boolean().optional(),
  /** Adds the per-week data the report charts draw. Off by default to keep check-ins small. */
  series: z.boolean().default(false),
});

const LiftFlags = z.object({ pr: z.array(PrKind), stall: z.boolean(), rpe_drift: z.boolean() });

export const LiftSummary = z.object({
  exercise: ExerciseRef,
  top_set: SetLine.extend({ date: LocalDate, days_ago: z.number().int().min(0) }),
  e1rm: E1rmChange.nullable(),
  flags: LiftFlags,
  /** series only. */
  e1rm_by_week: z.array(z.object({ week_of: LocalDate, e1rm_lb: z.number() })).optional(),
  /** series only. */
  exposures: z.number().int().min(0).optional(),
  /** Block periods only. */
  block: z
    .object({
      start_lb: z.number(),
      end_lb: z.number(),
      change_lb: z.number(),
      from_week: z.number().int(),
      display: z.string(),
    })
    .optional(),
});

const VolumeRow = z.object({
  hard_sets: z.number(),
  prior: z.number().nullable(),
  /** A typical range such as "10–14", not the lifter's own. */
  target: z.string().nullable(),
});

export const GetTrainingSummaryOutput = z.object({
  ...readEnvelope,
  period: DateSpan,
  compare: DateSpan.nullable(),
  program: z.object({ id: ProgramID, name: z.string(), week: z.number().int(), of: z.number().int() }).nullable(),
  adherence: z.object({
    sessions_done: z.number().int(),
    sessions_planned: z.number().int(),
    sets_done: z.number().int(),
    sets_planned: z.number().int(),
    pct: z.number().int().min(0).max(100),
    display: z.string(),
  }),
  lifts: z.array(LiftSummary),
  more_lifts: z.number().int().min(0),
  volume: z.union([z.array(VolumeRow.extend({ group: MuscleGroup })), z.array(VolumeRow.extend({ muscle: Muscle }))]),
  prs: z.array(z.object({ exercise: ExerciseRef, kind: PrKind, display: z.string() })),
  /** null without health:read; the caveats say so. */
  recovery: z
    .object({
      readiness_days: z.object({ green: z.number().int(), yellow: z.number().int(), red: z.number().int() }),
      display: z.string(),
      /** series only. */
      days: z.array(z.object({ date: LocalDate, band: ReadinessBand, word: z.string() })).optional(),
    })
    .nullable(),
  /** Block periods with series only. */
  weeks: z
    .array(
      z.object({
        week: z.number().int().min(1),
        from: LocalDate,
        sessions_done: z.number().int(),
        sessions_planned: z.number().int(),
        sets_done: z.number().int(),
        sets_planned: z.number().int(),
        deload: z.boolean(),
        missed: z.array(z.string()),
      }),
    )
    .optional(),
});

export const GetSessionsInput = z.object({
  period: Period.default("last_28_days"),
  detail: z.enum(["summary", "sets"]).default("summary"),
  /** Only sessions with it, and only its sets. */
  exercise_id: ExerciseID.optional(),
  /** Only exercises hitting it. */
  muscle: Muscle.optional(),
  limit: z.number().int().min(1).max(50).default(10),
  cursor: z.string().optional(),
});

const SessionSet = z.object({
  type: SetType,
  load_lb: z.number().nullable(),
  reps: z.number().int().nullable(),
  rpe: Rpe.nullable(),
  duration_s: z.number().int().nullable(),
  distance_m: z.number().nullable(),
  /** Uses this set's own RPE. null on warm-ups and sets the formula skips. */
  e1rm_lb: z.number().nullable(),
});

export const GetSessionsOutput = z.object({
  ...readEnvelope,
  sessions: z.array(
    z.object({
      id: SessionID,
      name: z.string(),
      date: LocalDate,
      days_ago: z.number().int().min(0),
      program: z.object({ name: z.string(), week: z.number().int(), version: z.number().int() }).nullable(),
      duration_min: z.number().int().nullable(),
      tonnage_lb: z.number(),
      readiness: ReadinessBand.nullable(),
      display: z.string(),
      adherence: z.object({ sets_done: z.number().int(), sets_planned: z.number().int() }).nullable(),
      exercises: z.array(
        z.object({
          exercise: ExerciseRef,
          /** "3 × 6–8 @ 8 · 185 lb". null if added on the fly. */
          prescribed: z.string().nullable(),
          /** detail "sets" only. */
          sets: z.array(SessionSet).optional(),
          display: z.string(),
          prs: z.array(PrKind),
          note: z.string().nullable(),
        }),
      ),
      more_exercises: z.number().int().min(0),
      note: z.string().nullable(),
    }),
  ),
});

export const GetExerciseProgressInput = z.object({
  exercise_id: ExerciseID,
  weeks: z.number().int().min(4).max(104).default(12),
});

const PrRecord = z.object({ value_lb: z.number(), display: z.string(), date: LocalDate });

export const GetExerciseProgressOutput = z.object({
  ...readEnvelope,
  exercise: ExerciseRef.extend({ muscles: z.array(Muscle) }),
  sessions_total: z.number().int().min(0),
  current: z.object({ e1rm_lb: z.number(), from: z.string(), date: LocalDate }).nullable(),
  e1rm_by_week: z.array(z.object({ week_of: LocalDate, e1rm_lb: z.number(), best_set: z.string() })),
  /** null from fewer than 3 exposures. */
  trend: z
    .object({
      slope_lb_per_week: z.number(),
      label: z.enum(["up", "flat", "down"]),
      weeks: z.number().int(),
      display: z.string(),
    })
    .nullable(),
  rep_maxes: z.array(z.object({ reps: z.number().int().min(1), load_lb: z.number(), date: LocalDate })),
  prs: z.object({ e1rm: PrRecord.nullable(), load: PrRecord.nullable() }),
  rpe_at_load: z.array(
    z.object({
      load_lb: z.number(),
      display: z.string(),
      sessions: z.number().int(),
      direction: z.enum(["easier", "same", "harder"]),
    }),
  ),
  flags: z.object({ stall: z.boolean(), rpe_drift: z.boolean() }),
});
