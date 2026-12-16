// The shapes calibration reads and returns.
import type { Exposure } from "../progression/types.ts";
import type { LoadingType, Tracking } from "../types.ts";
import type { Experience } from "./priors.ts";

export type CalibrationState = "finding" | "settling" | "calibrated";
export type CalibrationSource = "history" | "related" | "bodyweight" | "floor";

export interface Calibration {
  readonly state: CalibrationState;
  readonly source: CalibrationSource;
  /** The logged lift the first guess came from, for source "related". */
  readonly from_exercise_id: string | null;
  readonly e1rm_lb: number;
  readonly spread: number;
  readonly qualifying_sets: number;
  readonly sessions: number;
}

export interface CalibrationExercise {
  readonly id: string;
  readonly loading_type: LoadingType;
  readonly tracking: Tracking;
  readonly mechanic: "compound" | "isolation";
  readonly movement_pattern: string;
}

export interface CalibrationLifter {
  readonly experience: Experience;
  readonly sex: string | null;
  readonly bodyweight_lb: number | null;
  /** Sessions, on any lift, with a set at RPE 9 or 10: practice at rating effort. */
  readonly near_failure_sessions: number;
  /** The lifter's learned rating offset, when it has evidence; it replaces the lean by experience. */
  readonly rating_offset?: { readonly reps: number; readonly spread: number; readonly sessions: number } | null;
}

export interface CalibrationInput {
  readonly exercise: CalibrationExercise;
  readonly lifter: CalibrationLifter;
  /** This lift's sessions, most recent first. */
  readonly history: readonly Exposure[];
  readonly as_of: string;
}

/** Another lift's calibration, or null when Topset has never seen it. */
export type ResolveRelated = (id: string) => Calibration | null;
