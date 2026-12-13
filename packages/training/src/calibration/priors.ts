// Where a lift's first guess comes from when it has no history of its own:
// a related lift the lifter has logged, or their bodyweight.

/** e1RM of `id` ≈ ratio × e1RM of `from`. Spread is the ratio's own doubt. */
export interface LiftRatio {
  readonly from: string;
  readonly ratio: number;
  /** Used when the lifter's sex is female or not set. */
  readonly ratio_female?: number;
  readonly spread: number;
}

/**
 * Crowd strength data shaded down, and one controlled study for the Smith
 * machine. A lift across movement patterns gets a spread of at least 0.20,
 * so the warm-ups, not the ratio, settle its load.
 */
export const LIFT_RATIOS: Readonly<Record<string, LiftRatio>> = {
  "barbell-bench-press": { from: "back-squat", ratio: 0.75, ratio_female: 0.6, spread: 0.2 },
  deadlift: { from: "back-squat", ratio: 1.2, ratio_female: 1.23, spread: 0.2 },
  "front-squat": { from: "back-squat", ratio: 0.8, ratio_female: 0.83, spread: 0.1 },
  "smith-machine-squat": { from: "back-squat", ratio: 1, spread: 0.12 },
  "incline-barbell-bench-press": { from: "barbell-bench-press", ratio: 0.85, spread: 0.1 },
  "dumbbell-bench-press": { from: "barbell-bench-press", ratio: 0.38, spread: 0.15 },
  "smith-machine-bench-press": { from: "barbell-bench-press", ratio: 0.88, spread: 0.08 },
  "overhead-press": { from: "barbell-bench-press", ratio: 0.64, spread: 0.2 },
  "barbell-row": { from: "barbell-bench-press", ratio: 0.85, spread: 0.2 },
  "romanian-deadlift": { from: "deadlift", ratio: 0.7, spread: 0.15 },
};

export type Experience = "new" | "intermediate" | "advanced";

/** e1RM ÷ bodyweight by experience: [male, female]. Female is also used when sex is not set. */
const BODYWEIGHT: Readonly<Record<string, Readonly<Record<Experience, readonly [number, number]>>>> = {
  "back-squat": { new: [0.75, 0.5], intermediate: [1.25, 0.9], advanced: [1.75, 1.3] },
  "barbell-bench-press": { new: [0.6, 0.3], intermediate: [1, 0.6], advanced: [1.3, 0.85] },
  deadlift: { new: [1, 0.7], intermediate: [1.5, 1.1], advanced: [2, 1.6] },
  "overhead-press": { new: [0.4, 0.2], intermediate: [0.6, 0.4], advanced: [0.8, 0.55] },
  "barbell-row": { new: [0.5, 0.25], intermediate: [0.85, 0.5], advanced: [1.1, 0.7] },
};

export const BODYWEIGHT_SPREAD = 0.3;
export const BODYWEIGHT_SPREAD_NO_SEX = 0.35;
export const FLOOR_SPREAD = 0.4;

/** The bodyweight multiple for a lift, or null when the table has none. */
export function bodyweightRatio(id: string, experience: Experience, sex: string | null): number | null {
  const row = BODYWEIGHT[id];
  if (row === undefined) {
    return null;
  }
  const [male, female] = row[experience];
  return sex === "male" ? male : female;
}

/** The ratio to use for this lifter. */
export function ratioFor(entry: LiftRatio, sex: string | null): number {
  return sex === "male" ? entry.ratio : (entry.ratio_female ?? entry.ratio);
}
