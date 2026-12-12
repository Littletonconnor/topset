import type { Rpe } from "./types.ts";

/** True RPE: whole numbers from 6 to 10. Same list as the Rpe schema. */
export const RPE_VALUES: readonly Rpe[] = [6, 7, 8, 9, 10];

export function isRpe(value: number): value is Rpe {
  return RPE_VALUES.some((rpe) => rpe === value);
}

/**
 * Reps in reserve for an RPE. RPE 8 means two reps were left, so RIR = 10 − RPE.
 * RPE 6 is "4 or more" on the scale; the math uses 4.
 */
export function rirFromRpe(rpe: Rpe): number {
  return 10 - rpe;
}
