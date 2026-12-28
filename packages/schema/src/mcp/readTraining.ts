// The training reads: get_sessions and get_exercise_progress.
import { z } from "zod";
import { ExerciseID, SessionID } from "../ids.ts";
import { LocalDate, Rpe } from "../primitives.ts";
import { CardioEffort, ReadinessBand, SetType } from "../log.ts";
import { Muscle } from "../vocab.ts";
import { Cursor, ExerciseRef, Period, PrKind, readEnvelope } from "./envelope.ts";
import { AdjustedDay } from "./readPlan.ts";

export const GetSessionsInput = z.strictObject({
  period: Period.default("last_28_days"),
  detail: z
    .enum(["summary", "sets"])
    .default("summary")
    .describe('"summary": one line per exercise. "sets": every set with its e1RM.'),
  exercise_id: ExerciseID.optional().describe(
    "Only sessions with this exercise, and only its sets. Ids come from search_exercises.",
  ),
  muscle: Muscle.optional().describe("Only exercises that work this muscle."),
  limit: z.number().int().min(1).max(50).default(10).describe("Most sessions per page."),
  cursor: Cursor.optional(),
});

const SessionSet = z.object({
  type: SetType,
  load_lb: z.number().nullable(),
  load_in_doubt: z
    .literal(true)
    .optional()
    .describe(
      "The load looks mistyped and the lifter hasn't confirmed it: it counts toward no best. Ask, don't quote it.",
    ),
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
          /** Cardio's heart rate and how hard it felt, with a run's or walk's pace; null for a lift. */
          run: z
            .object({
              /** Runs and walks: "8:43 /mi", in the lifter's unit; null without both distance and time. */
              pace: z.string().nullable(),
              avg_bpm: z.number().int().nullable(),
              max_bpm: z.number().int().nullable(),
              /** In the lifter's words, not RPE; null when they didn't say. */
              effort: CardioEffort.nullable(),
              /** Seconds in heart rate zones 1 to 5, easiest first; left out when nothing measured them. */
              zone_seconds: z.array(z.number().int().min(0)).length(5).optional(),
              /** detail "sets" only: each split, "Mile 1 · 8:58 · 141 bpm". */
              splits: z.array(z.string()).optional(),
            })
            .nullable(),
        }),
      ),
      more_exercises: z.number().int().min(0),
      note: z.string().nullable(),
    }),
  ),
  /**
   * The active program's rest days, moved days and lighter days dated in the
   * period, with the lifter's reason: on the first page with no exercise or
   * muscle filter, else empty.
   */
  adjusted: z.array(AdjustedDay),
});

export const GetExerciseProgressInput = z.strictObject({
  exercise_id: ExerciseID.describe('The exercise, such as "back-squat". Ids come from search_exercises.'),
  weeks: z.number().int().min(4).max(104).default(12).describe("How many weeks of weekly bests, ending this week."),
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
  /**
   * One row per rep count, 1 to 10. best: the heaviest load done for at least
   * that many reps (its reps can be more: 125 × 5 also stands for 4).
   * estimate_lb: the load for those reps with none left at the latest e1RM.
   */
  records: z.array(
    z.object({
      reps: z.number().int().min(1).max(10),
      best: z.object({ load_lb: z.number(), reps: z.number().int().min(1), date: LocalDate }).nullable(),
      estimate_lb: z.number().nullable(),
      display: z.string(),
    }),
  ),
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
  /**
   * "Is my RPE accurate?", from what the lifter did next: each set rated 8
   * or harder in the last 8 weeks says how many reps were possible (reps +
   * reps left). beaten lists the ones a later set at the same or a heavier
   * load went past, so those ratings ran hard. It can't show a rating ran
   * easy: that needs a set to failure. null with fewer than 3 such sets.
   */
  rpe_check: z
    .object({
      checked: z.number().int(),
      beaten: z.array(z.object({ date: LocalDate, display: z.string(), by_reps: z.number().int().min(1) })).max(10),
      display: z.string(),
    })
    .nullable(),
  /**
   * How sure Topset is of this lift's strength, rebuilt from the logged sets.
   * finding: 20% or more either way, so propose reps and RPE, not a load.
   * null for lifts not logged with a load.
   */
  calibration: z
    .object({
      state: z.enum(["finding", "settling", "calibrated"]),
      source: z.enum(["history", "related", "bodyweight", "floor"]),
      /** The logged lift the first guess came from, for source related. */
      from_exercise_id: z.string().nullable(),
      e1rm_lb: z.number(),
      low_lb: z.number(),
      high_lb: z.number(),
      display: z.string(),
    })
    .nullable(),
  /**
   * Holds, carries and cardio: each session's own best, in place of an e1RM.
   * value is seconds for longest_hold, pounds for heaviest_carry and metres
   * for farthest; quote display. null for lifts in reps.
   */
  measure: z
    .object({
      kind: z.enum(["longest_hold", "heaviest_carry", "farthest"]),
      title: z.string(),
      best: z.object({ value: z.number(), date: LocalDate, display: z.string() }).nullable(),
      by_session: z.array(z.object({ date: LocalDate, value: z.number(), display: z.string() })),
    })
    .nullable(),
});
