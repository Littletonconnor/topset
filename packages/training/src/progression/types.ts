import type { DistanceUnit } from "../measures.ts";
import type { ExerciseInput, GymInput, Range, SetInput, StepsInput } from "../types.ts";

/** ProgressionRule from program.ts. Defaults match the schema. */
export type ProgressionRule =
  | { readonly kind: "double"; readonly miss_limit?: number; readonly miss_action?: "hold" | "drop_5" | "drop_10" }
  | { readonly kind: "fixed" }
  | { readonly kind: "ai"; readonly fallback?: "double" | "fixed" };

/** Target from program.ts. */
export type Target =
  | { readonly kind: "load"; readonly load_lb: number }
  | { readonly kind: "pct_e1rm"; readonly pct: number; readonly max_lb?: number | null }
  | { readonly kind: "rpe" }
  | { readonly kind: "bodyweight"; readonly added_lb?: number | null }
  | {
      readonly kind: "time";
      readonly seconds: number;
      readonly max_seconds?: number | null;
      readonly load_lb?: number | null;
    }
  | {
      readonly kind: "distance";
      readonly meters: number;
      readonly max_meters?: number | null;
      readonly load_lb?: number | null;
      readonly seconds?: number | null;
    }
  | { readonly kind: "assisted"; readonly assist_lb: number };

export interface PrescriptionInput {
  readonly sets: number;
  readonly reps: Range | null;
  readonly rpe: Range | null;
  readonly target: Target;
  readonly scheme?: "straight" | "top_backoff" | "rest_pause" | "myo_reps" | "drop";
  readonly step_lb?: number | null;
}

export interface Deload {
  readonly sets_delta: number;
  readonly load_pct: number;
}

/** One past session of this slot: its logged sets. Most recent first in a history. */
export interface Exposure {
  readonly local_date: string;
  readonly sets: readonly SetInput[];
  /** True when that session fell in a deload week; it is ignored for progression. */
  readonly deload?: boolean;
}

export interface NextTargetInput {
  readonly rule: ProgressionRule;
  readonly prescription: PrescriptionInput;
  readonly exercise: Pick<ExerciseInput, "loading_type" | "tracking"> & {
    /** Catalog `distance_unit`, for the words of a distance target. */
    readonly distance_unit?: DistanceUnit | null;
  };
  /** Most recent first. history[0] is normally the session that just finished. */
  readonly history: readonly Exposure[];
  /** The load the slot was set to before this session (the old NextTarget), if any. */
  readonly current_load_lb?: number | null;
  /** Best recent e1RM for the exercise, for pct_e1rm and rpe targets and first times. */
  readonly e1rm_lb?: number | null;
  readonly gym?: GymInput;
  readonly steps?: StepsInput;
  /** The Deload when the coming week is a deload week, else null. */
  readonly deload_next?: Deload | null;
  /** For "ai": days since that AI's last accepted or pending load proposal; null if never. */
  readonly ai_quiet_days?: number | null;
  /** For "ai": the connection's name in messages ("Claude"). */
  readonly ai_name?: string;
  /**
   * Beginner linear progression (a new lifter's barbell compound, see linearFor): every set at the bottom of the
   * range or better, at or under the RPE target, earns the step. Default false.
   */
  readonly linear?: boolean;
  /** How sure Topset is of this lift's strength; a lift still settling may rise 10% a session, not 5%. Default calibrated. */
  readonly calibration_state?: "finding" | "settling" | "calibrated";
  /** Whole reps the lifter's ratings run easy (+) or hard (−), from `appliedOffset`; ratings are read through it. Default 0. */
  readonly rating_offset?: number;
  /**
   * This lift's pace in percent of e1RM a week, from its own log (`pace` with source "log"); null while it rests on
   * the prior. A lift climbing fast enough to cover two load steps between sessions takes both.
   */
  readonly pace_pct_per_week?: number | null;
}

export type Decision =
  | "add_load"
  | "add_reps"
  | "add_time"
  | "add_distance"
  | "hold"
  | "drop"
  | "deload"
  | "first_time";

/** The first sets of a lift, one step heavier than the rest while the lift moves up one set at a time. */
export interface FirstSets {
  /** How many sets, from set 1. */
  readonly sets: number;
  readonly load_lb: number;
  readonly reps: Range;
}

/** The NextTarget row, minus ids. */
export interface NextTargetResult {
  readonly load_lb: number | null;
  readonly reps: Range | null;
  /** The first sets when they take the next load before the others; `load_lb` is then the others'. */
  readonly first_sets?: FirstSets | undefined;
  /** The set that goes for one more rep than last time, from 0, when reps grow one set at a time. */
  readonly one_more?: number | undefined;
  /** Seconds per set, for types with time. Absent for rep-based types. */
  readonly seconds?: Range | null;
  /** Metres per set, for types with distance. Absent for rep-based types. */
  readonly distance_m?: Range | null;
  /** Sets to add or remove next time (deload weeks only). */
  readonly sets_delta: number;
  readonly decision: Decision;
  /** House voice, at most 80 characters: "Hit 8, 8, 8. Adding 5 lb." */
  readonly because: string;
  /** Which rule produced it; an "ai" rule reports its fallback once it runs. */
  readonly rule_applied: "double" | "fixed" | "ai";
}

/** The AI rule falls back after this many days without a proposal. */
export const AI_FALLBACK_DAYS = 10;
