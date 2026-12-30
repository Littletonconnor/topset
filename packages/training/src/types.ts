// Input shapes for the math. Field names match packages/schema (the Zod
// contract on the canvas "Data & MCP contracts" page), but only the fields the
// math reads, so callers can pass a full LoggedSet or a slimmed-down row.
// All weights are pounds. All dates are local "YYYY-MM-DD" strings.

export type Rpe = 6 | 7 | 8 | 9 | 10;

export type SetType = "warmup" | "working" | "drop" | "failure" | "mini";

export type Tracking =
  | "weight_reps"
  | "reps"
  | "assisted_reps"
  | "time"
  | "weight_time"
  | "weight_distance"
  | "distance_time";

export type LoadingType = "barbell" | "dumbbell" | "machine" | "cable" | "bodyweight" | "time";

export type Laterality = "bilateral" | "unilateral";

/** The parts of a LoggedSet the math reads. */
export interface SetInput {
  readonly type: SetType;
  readonly amrap?: boolean;
  /** External load. Added load for BW+ sets; assistance for assisted sets. */
  readonly load_lb: number | null;
  /** Per side when unilateral. */
  readonly reps: number | null;
  readonly rpe: number | null;
  /** Set when left and right are logged as separate sets. */
  readonly side?: "left" | "right" | null;
  readonly duration_s?: number | null;
  /** Metres, for carries and cardio. */
  readonly distance_m?: number | null;
}

/** The parts of a catalog Exercise the math reads. */
export interface ExerciseInput {
  readonly id: string;
  readonly primary_muscles: readonly string[];
  readonly secondary_muscles: readonly string[];
  readonly loading_type: LoadingType;
  readonly laterality: Laterality;
  readonly tracking: Tracking;
}

export interface SessionExerciseInput {
  readonly exercise_id: string;
  readonly sets: readonly SetInput[];
}

export interface SessionInput {
  readonly id?: string;
  readonly local_date: string;
  readonly status?: "in_progress" | "completed" | "discarded";
  readonly bodyweight_lb?: number | null;
  /** The program day it fulfilled; null for an ad-hoc workout. Adherence matches on it. */
  readonly day_key?: string | null;
  readonly exercises: readonly SessionExerciseInput[];
}

export interface Range {
  readonly min: number;
  readonly max: number;
}

/** Gym equipment, as on the Gym entity. */
export interface GymInput {
  readonly bar_lb: number;
  /** Plate sizes you own in pairs. Each size is assumed available as many times as needed. */
  readonly plates_lb: readonly number[];
  readonly dumbbells: { readonly min_lb: number; readonly max_lb: number; readonly step_lb: number };
  readonly machine_step_lb: number;
  /**
   * Set by gymForLift. Absent: the gym's own bar, which no load goes under. "usual": what this kind of bar mostly
   * weighs, so a lighter load stands. "one_end": a landmine, plates on one end and the bar not counted.
   */
  readonly bar_is?: "usual" | "one_end";
  /** Set by gymForLift. Where a stack's steps start, when not at 0: 10, 25, 40 is 15 lb steps from 10. */
  readonly machine_base_lb?: number;
}

/** Settings.steps_lb: the default "next weight up" per loading type. */
export interface StepsInput {
  readonly barbell: number;
  readonly dumbbell: number;
  readonly machine: number;
  readonly cable: number;
}

export const DEFAULT_GYM: GymInput = {
  bar_lb: 45,
  plates_lb: [45, 35, 25, 10, 5, 2.5],
  dumbbells: { min_lb: 5, max_lb: 100, step_lb: 5 },
  machine_step_lb: 5,
};

export const DEFAULT_STEPS: StepsInput = { barbell: 5, dumbbell: 5, machine: 5, cable: 5 };
