import { effectiveLoad } from "./e1rm.ts";
import type { ExerciseInput, SetInput } from "./types.ts";

/** RPE 7 is about three reps from failure, the usual line for a set that builds muscle. */
export const HARD_SET_MIN_RPE = 7;

/** A set with reps, or a timed set with time on it. 0-rep attempts did no work. */
export function didWork(set: Pick<SetInput, "reps" | "duration_s">): boolean {
  if (set.reps !== null) {
    return set.reps > 0;
  }
  return (set.duration_s ?? 0) > 0;
}

/**
 * A mini set (rest-pause, myo-reps) or a drop: more reps in the same set,
 * after a short pause or at a lighter weight. It belongs to the working set
 * logged before it.
 */
export function isSetPart(set: Pick<SetInput, "type">): boolean {
  return set.type === "mini" || set.type === "drop";
}

/** How much one mini or drop adds to Sets per muscle: two of them make one more set. */
export const SET_PART_CREDIT = 0.5;

/**
 * A working, drop, failure or AMRAP set with RPE ≥ 7, or no RPE logged
 * (an unrated work set is assumed hard rather than dropped from volume).
 */
export function isHardSet(set: SetInput): boolean {
  if (set.type === "warmup") {
    return false;
  }
  if (!didWork(set)) {
    return false;
  }
  return set.rpe === null || set.rpe >= HARD_SET_MIN_RPE;
}

/**
 * How many hard sets one logged row is worth. When left and right are logged
 * as separate rows, each row is half a set, so one set per side counts once.
 * A mini or drop is worth SET_PART_CREDIT: a rest-pause set with two minis
 * counts as two sets, and myo-reps with four as three.
 */
export function hardSetCredit(set: SetInput): number {
  if (!isHardSet(set)) {
    return 0;
  }
  const credit = isSetPart(set) ? SET_PART_CREDIT : 1;
  return set.side === "left" || set.side === "right" ? credit / 2 : credit;
}

/**
 * Load × reps for one set. Warm-ups are 0. A unilateral set logged once
 * (reps per side) counts both sides; a side-logged row counts its own side.
 */
export function setTonnage(
  set: SetInput,
  exercise: Pick<ExerciseInput, "tracking" | "loading_type" | "laterality">,
  bodyweightLb: number | null = null,
): number {
  if (set.type === "warmup" || set.reps === null || set.reps <= 0) {
    return 0;
  }
  const load = effectiveLoad(set, exercise, bodyweightLb);
  if ("skipped" in load) {
    return 0;
  }
  const bothSides = exercise.laterality === "unilateral" && (set.side ?? null) === null;
  return load.load_lb * set.reps * (bothSides ? 2 : 1);
}

/** A working set's load and reps, or null for a warm-up, a set with no reps, or a load that cannot be counted. */
function scoredLoad(
  set: SetInput,
  exercise: Pick<ExerciseInput, "tracking" | "loading_type">,
  bodyweightLb: number | null,
): { readonly load_lb: number; readonly reps: number } | null {
  if (set.type === "warmup" || set.reps === null || set.reps <= 0) {
    return null;
  }
  const load = effectiveLoad(set, exercise, bodyweightLb);
  return "skipped" in load ? null : { load_lb: load.load_lb, reps: set.reps };
}

/** Heaviest non-warm-up set; ties go to more reps, then the earlier set. */
export function topSet(
  sets: readonly SetInput[],
  exercise: Pick<ExerciseInput, "tracking" | "loading_type">,
  bodyweightLb: number | null = null,
): { readonly set_index: number; readonly load_lb: number; readonly reps: number } | null {
  let best: { set_index: number; load_lb: number; reps: number } | null = null;
  for (const [index, set] of sets.entries()) {
    const scored = scoredLoad(set, exercise, bodyweightLb);
    const better =
      scored !== null &&
      (best === null || scored.load_lb > best.load_lb || (scored.load_lb === best.load_lb && scored.reps > best.reps));
    if (better) {
      best = { set_index: index, ...scored };
    }
  }
  return best;
}
