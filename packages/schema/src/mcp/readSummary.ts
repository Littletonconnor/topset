// get_training_summary: a period at a glance, the figures check-ins and
// block reviews quote.
import { z } from "zod";
import { ProgramID } from "../ids.ts";
import { LocalDate } from "../primitives.ts";
import { ReadinessBand } from "../log.ts";
import { Muscle, MuscleGroup } from "../vocab.ts";
import { CompareTo, DateSpan, E1rmChange, ExerciseRef, Period, PrKind, readEnvelope, SetLine } from "./envelope.ts";

export const GetTrainingSummaryInput = z.strictObject({
  period: Period.default("this_week"),
  compare_to: CompareTo.default("prior_period"),
  volume_by: z
    .enum(["group", "muscle"])
    .default("group")
    .describe("Hard sets per muscle group (chest, back, shoulders …) or per muscle."),
  include_recovery: z
    .boolean()
    .optional()
    .describe("Readiness days in the period. Needs health:read; defaults to on when granted."),
  series: z
    .boolean()
    .default(false)
    .describe("Adds the per-week data report charts draw. Off by default to keep the answer small."),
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
  /** The research range such as "10–20", not the lifter's own. */
  target: z.string().nullable(),
  /** Against the target: "low_edge" and "high_edge" are within one set of it. null for muscles. */
  status: z.enum(["low", "low_edge", "ok", "high_edge", "high"]).nullable(),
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
    /** null when nothing was planned (no program, or an off week). */
    pct: z.number().int().min(0).max(100).nullable(),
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
  /**
   * Whether a deload week is due, to offer and never force: 2 or more lifts
   * stalled (reason stalls), or 5 training weeks since the last deload with
   * none planned next week (reason weeks).
   */
  deload: z.object({
    due: z.boolean(),
    reason: z.enum(["stalls", "weeks"]).nullable(),
    display: z.string().nullable(),
  }),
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
