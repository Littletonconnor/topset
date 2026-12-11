import { isRpe, rirFromRpe } from "./rpe.ts";
import type { ExerciseInput, SetInput } from "./types.ts";

/** Past this many reps-to-failure, rep-based 1RM estimates stop being trustworthy. */
export const MAX_REPS_TO_FAILURE = 12;

export type E1rmSkip =
  | "warmup"
  | "not_load_based"
  | "missing_reps"
  | "zero_reps"
  | "missing_load"
  | "needs_bodyweight"
  | "invalid_rpe"
  | "too_many_reps";

export type E1rmResult =
  | {
      readonly e1rm_lb: number;
      /** The load the estimate used: bodyweight ± load for BW+ and assisted sets. */
      readonly load_lb: number;
      readonly reps: number;
      readonly rir: number;
      /** True when the set had no RPE, so RIR 0 (a set to failure) was assumed. */
      readonly rpe_assumed: boolean;
    }
  | { readonly e1rm_lb: null; readonly skipped: E1rmSkip };

/**
 * Epley with reps in reserve: load × (1 + (reps + RIR) / 30), rounded to whole lb.
 * A set where reps + RIR = 1 is a true single, so the estimate is the load itself.
 *
 * Done in integers (quarter pounds, half reps) so TypeScript and Swift round
 * identically: 185 × 8 @ 9 is exactly 240.5 and always rounds up to 241.
 */
export function epleyRir(loadLb: number, reps: number, rir: number): number {
  const quarterLb = Math.round(loadLb * 4);
  const halfRir = Math.round(rir * 2);
  const repsToFailureX2 = 2 * reps + halfRir;
  if (repsToFailureX2 <= 2) {
    return Math.round(quarterLb / 4);
  }
  const numerator = quarterLb * (60 + repsToFailureX2);
  const denominator = 240;
  return Math.floor((2 * numerator + denominator) / (2 * denominator));
}

/**
 * The load that counts for e1RM and tonnage, or a reason there is none.
 * Bodyweight lifts count your bodyweight: BW+ (push-ups, weighted pull-ups)
 * add the logged load to it, assisted lifts subtract the assistance.
 */
export function effectiveLoad(
  set: Pick<SetInput, "load_lb">,
  exercise: Pick<ExerciseInput, "tracking" | "loading_type">,
  bodyweightLb: number | null,
): EffectiveLoad {
  switch (exercise.tracking) {
    case "reps": {
      return bodyweightPlus(set, bodyweightLb);
    }
    case "weight_reps": {
      if (exercise.loading_type === "bodyweight") {
        return bodyweightPlus(set, bodyweightLb);
      }
      return set.load_lb === null ? { skipped: "missing_load" } : { load_lb: set.load_lb };
    }
    case "assisted_reps": {
      return bodyweightMinus(set, bodyweightLb);
    }
    case "time":
    case "weight_time":
    case "weight_distance":
    case "distance_time": {
      return { skipped: "not_load_based" };
    }
  }
}

type EffectiveLoad = { readonly load_lb: number } | { readonly skipped: E1rmSkip };

/** BW+ lifts (push-ups, weighted pull-ups): bodyweight plus the logged load. */
function bodyweightPlus(set: Pick<SetInput, "load_lb">, bodyweightLb: number | null): EffectiveLoad {
  if (bodyweightLb === null) {
    return { skipped: "needs_bodyweight" };
  }
  return { load_lb: bodyweightLb + (set.load_lb ?? 0) };
}

/** Assisted lifts: bodyweight minus the assistance. */
function bodyweightMinus(set: Pick<SetInput, "load_lb">, bodyweightLb: number | null): EffectiveLoad {
  if (bodyweightLb === null) {
    return { skipped: "needs_bodyweight" };
  }
  const load = bodyweightLb - (set.load_lb ?? 0);
  return load > 0 ? { load_lb: load } : { skipped: "missing_load" };
}

/** e1RM for one logged set, or why it has none. Warm-ups never count. */
export function setE1rm(
  set: SetInput,
  exercise: Pick<ExerciseInput, "tracking" | "loading_type">,
  bodyweightLb: number | null = null,
): E1rmResult {
  if (set.type === "warmup") {
    return { e1rm_lb: null, skipped: "warmup" };
  }
  const load = effectiveLoad(set, exercise, bodyweightLb);
  if ("skipped" in load) {
    return { e1rm_lb: null, skipped: load.skipped };
  }
  if (set.reps === null) {
    return { e1rm_lb: null, skipped: "missing_reps" };
  }
  if (set.reps <= 0) {
    return { e1rm_lb: null, skipped: "zero_reps" };
  }
  if (set.rpe !== null && !isRpe(set.rpe)) {
    return { e1rm_lb: null, skipped: "invalid_rpe" };
  }
  const rir = set.rpe === null ? 0 : rirFromRpe(set.rpe);
  if (set.reps + rir > MAX_REPS_TO_FAILURE) {
    return { e1rm_lb: null, skipped: "too_many_reps" };
  }
  return {
    e1rm_lb: epleyRir(load.load_lb, set.reps, rir),
    load_lb: load.load_lb,
    reps: set.reps,
    rir,
    rpe_assumed: set.rpe === null,
  };
}

/** The best e1RM among sets (a session's e1RM is its best set, not an average). */
export function bestE1rm(
  sets: readonly SetInput[],
  exercise: Pick<ExerciseInput, "tracking" | "loading_type">,
  bodyweightLb: number | null = null,
): { readonly e1rm_lb: number; readonly set_index: number } | null {
  let best: { e1rm_lb: number; set_index: number } | null = null;
  for (const [index, set] of sets.entries()) {
    const result = setE1rm(set, exercise, bodyweightLb);
    if (result.e1rm_lb !== null && (best === null || result.e1rm_lb > best.e1rm_lb)) {
      best = { e1rm_lb: result.e1rm_lb, set_index: index };
    }
  }
  return best;
}

/**
 * Inverse of epleyRir: the load that lands `reps` at `rir` for a given e1RM.
 * Used for "pct_e1rm" and "rpe" targets. Not snapped to plates; see snapLoad.
 */
export function loadForReps(e1rmLb: number, reps: number, rir: number): number {
  const repsToFailure = reps + rir;
  if (repsToFailure <= 1) {
    return e1rmLb;
  }
  return (e1rmLb * 30) / (30 + repsToFailure);
}
