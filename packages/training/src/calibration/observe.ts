// What one session says about a lift's strength: its best working set as an
// e1RM, read with the lifter's lean toward over-rating effort, and how noisy
// that reading is. Sets up to 20 reps count, and an easy set (RPE 6 or
// lower) counts as 4 reps left, the least it means; both read noisier.
import { effectiveLoad } from "../e1rm.ts";
import type { SetInput } from "../types.ts";
import type { Experience } from "./priors.ts";
import type { CalibrationExercise, CalibrationInput, CalibrationLifter } from "./types.ts";

const SET_NOISE = 0.085;
const MAX_REPS = 20;
/** Past this many reps the e1RM formula drifts further: the reading is noisier still. */
const HIGH_REPS = 15;
/** A rating this low or lower is "4 or more reps left": read as 4, the least it means. */
const OPEN_ENDED_RPE = 6;

export interface Observation {
  readonly z: number;
  readonly r: number;
  readonly count: number;
}

const BIAS: Readonly<Record<Experience, { readonly reps: number; readonly sd: number }>> = {
  new: { reps: 1, sd: 2 },
  intermediate: { reps: 0.5, sd: 1 },
  advanced: { reps: 0, sd: 0.7 },
};

/**
 * The lifter's lean toward calling sets harder than they were, in reps, and
 * its doubt: their learned rating offset once later sets have taught it,
 * else a lean by experience that shrinks with practice near failure.
 */
export function rirBias(lifter: CalibrationLifter): { readonly reps: number; readonly sd: number } {
  const taught = lifter.rating_offset;
  if (taught !== null && taught !== undefined && taught.sessions > 0) {
    return { reps: taught.reps, sd: taught.spread };
  }
  const learned = 1 - Math.min(lifter.near_failure_sessions, 6) / 12;
  const base = BIAS[lifter.experience];
  return { reps: base.reps * learned, sd: base.sd * learned };
}

function noiseFor(exercise: CalibrationExercise, reps: number, assumed: boolean): number {
  const lowerMachine =
    exercise.loading_type === "machine" && ["squat", "hinge", "lunge"].includes(exercise.movement_pattern);
  let mult = exercise.mechanic === "isolation" || exercise.loading_type === "dumbbell" ? 1.5 : 1;
  if (lowerMachine || reps >= 11 || assumed) {
    mult = 2;
  }
  if (reps > HIGH_REPS) {
    mult = 3;
  }
  return SET_NOISE * mult;
}

/** A set that says something about strength: a working set of 1–20 reps with a load. */
function qualifyingLoad(input: CalibrationInput, set: SetInput): number | null {
  const reps = set.reps ?? 0;
  if (set.type !== "working" && set.type !== "failure") {
    return null;
  }
  if (reps < 1 || reps > MAX_REPS) {
    return null;
  }
  const load = effectiveLoad(set, input.exercise, input.lifter.bodyweight_lb);
  return "skipped" in load ? null : load.load_lb;
}

/** Reps left a rating means: none for an unrated set and 4 for RPE 6 or lower (the least each means, both assumed), else 10 − RPE plus the lifter's lean. */
function repsLeft(rpe: number | null, lean: number): { readonly rir: number; readonly assumed: boolean } {
  if (rpe === null) {
    return { rir: 0, assumed: true };
  }
  return rpe <= OPEN_ENDED_RPE ? { rir: 10 - OPEN_ENDED_RPE, assumed: true } : { rir: 10 - rpe + lean, assumed: false };
}

/** The session's best qualifying set as an e1RM, with its noise, and how many sets qualified. */
export function observe(input: CalibrationInput, sets: readonly SetInput[]): Observation | null {
  const bias = rirBias(input.lifter);
  let best: Observation | null = null;
  let count = 0;
  for (const set of sets) {
    const load = qualifyingLoad(input, set);
    if (load === null) {
      continue;
    }
    count += 1;
    const reps = set.reps ?? 0;
    const { rir, assumed } = repsLeft(set.rpe, bias.reps);
    const z = load * (1 + (reps + rir) / 30);
    const r = Math.hypot(noiseFor(input.exercise, reps, assumed), 0.04 * bias.sd);
    if (best === null || z > best.z) {
      best = { z, r, count: 0 };
    }
  }
  return best === null ? null : { ...best, count };
}
