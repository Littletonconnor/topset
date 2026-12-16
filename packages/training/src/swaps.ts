// Swaps that keep the stimulus: other lifts for the same muscle, ranked so
// the first one trains it most like the lift it replaces, fits the gym and
// the lifter's constraints, and starts near its weight.
import { LIFT_RATIOS, ratioFor } from "./calibration/priors.ts";
import { GROUP_OF, isMuscle } from "./muscles.ts";
import { clip } from "./progression/voice.ts";

/**
 * Lifts that load their muscle at long lengths, which grows it at least as
 * well: seated over lying leg curls, overhead over pushdown triceps work.
 */
export const LONG_LENGTH: ReadonlySet<string> = new Set([
  "seated-leg-curl",
  "overhead-cable-triceps-extension",
  "overhead-dumbbell-triceps-extension",
  "incline-dumbbell-curl",
  "bayesian-cable-curl",
  "romanian-deadlift",
  "dumbbell-romanian-deadlift",
  "stiff-leg-deadlift",
  "bulgarian-split-squat",
  "front-foot-elevated-split-squat",
  "cable-fly",
  "dumbbell-fly",
  "deficit-push-up",
  "standing-calf-raise",
  "reverse-nordic",
  "sissy-squat",
]);

/** Ways of tracking a set by reps: these swap for each other. Every other way swaps only for itself. */
const BY_REPS = new Set(["weight_reps", "reps", "assisted_reps"]);
/** Equipment every gym has. */
const ALWAYS = new Set(["bodyweight"]);
const SAME_MUSCLE = 8;
const SAME_PATTERN = 4;
const DONE_BEFORE = 2;
const LONG = 1;
const SAME_LOADING = 1;

export interface SwapExercise {
  readonly id: string;
  readonly movement_pattern: string;
  readonly primary_muscles: readonly string[];
  readonly equipment: readonly string[];
  readonly loading_type: string;
  readonly tracking: string;
}

export interface SwapInput {
  readonly exercise: SwapExercise;
  /** Every lift that could take its place, in catalog order: ties keep it. */
  readonly catalog: readonly SwapExercise[];
  /** The gym's equipment; null means any gym. */
  readonly equipment?: readonly string[] | null;
  /** Movement patterns the lifter's constraints point away from (`avoidedPatterns`). */
  readonly avoid_patterns?: readonly string[];
  /** Lifts the lifter has logged before. */
  readonly logged?: readonly string[];
  /** At most this many; default 12. */
  readonly limit?: number;
}

export interface SwapCandidate {
  readonly id: string;
  readonly score: number;
  /** House voice, at most 80 characters: "Same muscle and movement, done before." */
  readonly because: string;
}

/** The group a lift's main muscle rolls up into, else the muscle itself. */
function mainGroup(exercise: SwapExercise): string | null {
  const main = exercise.primary_muscles[0];
  if (main === undefined) {
    return null;
  }
  return isMuscle(main) ? (GROUP_OF[main] ?? main) : main;
}

function sameTracking(candidate: SwapExercise, exercise: SwapExercise): boolean {
  return (
    candidate.tracking === exercise.tracking || (BY_REPS.has(candidate.tracking) && BY_REPS.has(exercise.tracking))
  );
}

function inGym(candidate: SwapExercise, equipment: readonly string[] | null | undefined): boolean {
  if (equipment === null || equipment === undefined) {
    return true;
  }
  return candidate.equipment.every((item) => ALWAYS.has(item) || equipment.includes(item));
}

function fits(candidate: SwapExercise, input: SwapInput): boolean {
  const { exercise } = input;
  const group = mainGroup(candidate);
  return (
    candidate.id !== exercise.id &&
    sameTracking(candidate, exercise) &&
    group !== null &&
    group === mainGroup(exercise) &&
    !(input.avoid_patterns ?? []).includes(candidate.movement_pattern) &&
    inGym(candidate, input.equipment)
  );
}

function because(found: { sameMuscle: boolean; samePattern: boolean; done: boolean; long: boolean }): string {
  let lead = "Same muscle group";
  if (found.sameMuscle) {
    lead = found.samePattern ? "Same muscle and movement" : "Same main muscle";
  }
  const tail = [found.done ? "done before" : null, found.long ? "loads the muscle long" : null].filter(
    (part) => part !== null,
  );
  return clip(`${[lead, ...tail].join(", ")}.`);
}

/**
 * Lifts to swap in, best first. Each trains the same main muscle group, is
 * tracked the same way (any of weight and reps, reps, or assisted reps), fits the gym and avoids the patterns the lifter's
 * constraints name. They rank by the same main muscle, then the same
 * movement, then lifts the lifter has done, then long-length lifts, then
 * the same kind of load; ties keep catalog order.
 */
export function swapCandidates(input: SwapInput): SwapCandidate[] {
  const logged = new Set(input.logged ?? []);
  const main = input.exercise.primary_muscles[0];
  const scored = input.catalog.flatMap((candidate, index) => {
    if (!fits(candidate, input)) {
      return [];
    }
    const found = {
      sameMuscle: candidate.primary_muscles[0] === main,
      samePattern: candidate.movement_pattern === input.exercise.movement_pattern,
      done: logged.has(candidate.id),
      long: LONG_LENGTH.has(candidate.id),
    };
    const score =
      (found.sameMuscle ? SAME_MUSCLE : 0) +
      (found.samePattern ? SAME_PATTERN : 0) +
      (found.done ? DONE_BEFORE : 0) +
      (found.long ? LONG : 0) +
      (candidate.loading_type === input.exercise.loading_type ? SAME_LOADING : 0);
    return [{ id: candidate.id, score, because: because(found), index }];
  });
  return scored
    .toSorted((a, b) => b.score - a.score || a.index - b.index)
    .slice(0, input.limit ?? 12)
    .map(({ id, score, because: text }) => ({ id, score, because: text }));
}

/**
 * The swapped-in lift's first e1RM from the one it replaces, when the two
 * are related in `LIFT_RATIOS` (one from the other, or both from the same
 * lift), so it starts near its weight; null when they aren't. Whole pounds.
 */
export function swapE1rm(
  replaced: { readonly id: string; readonly e1rm_lb: number },
  toId: string,
  sex: string | null,
): number | null {
  const fromId = replaced.id;
  const e1rmLb = replaced.e1rm_lb;
  const to = LIFT_RATIOS[toId];
  const from = LIFT_RATIOS[fromId];
  let factor: number | null = null;
  if (to?.from === fromId) {
    factor = ratioFor(to, sex);
  } else if (from?.from === toId) {
    factor = 1 / ratioFor(from, sex);
  } else if (to !== undefined && from !== undefined && to.from === from.from) {
    factor = ratioFor(to, sex) / ratioFor(from, sex);
  }
  return factor === null || e1rmLb <= 0 ? null : Math.round(e1rmLb * factor);
}
