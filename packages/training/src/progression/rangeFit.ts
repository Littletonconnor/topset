// The opening load when a lift comes back at another rep range: a new
// program, a changed plan, or heavy and light days of the same lift. A load
// earned at 6–8 is wrong for 10–14, so it is worked out again from what the
// lifter did last time.
import { epleyRir, loadForReps, MAX_REPS_TO_FAILURE } from "../e1rm.ts";
import { lighterLoad, snapLoad } from "../loads.ts";
import { DEFAULT_GYM } from "../types.ts";
import type { Range } from "../types.ts";
import type { Kit } from "./inSession.ts";
import { clip, loadText } from "./voice.ts";

/** How far past the range, in reps, the load may land before it is worked out again. */
const TOLERANCE_REPS = 0.5;

export interface LiftedSet {
  readonly load_lb: number;
  readonly reps: number;
  readonly rpe: number | null;
}

export interface RangeFitInput {
  /** The load the lift would open at, from the range it was last done in. */
  readonly load_lb: number;
  /** The last session's working sets. */
  readonly last: readonly LiftedSet[];
  /** Today's rep range and the top of its RPE. */
  readonly target: { readonly reps: Range; readonly rpe_max: number };
}

export interface RangeFit {
  readonly load_lb: number;
  /** The reps to aim for at that load, always inside the range. */
  readonly reps: number;
  /** House voice, at most 80 characters. */
  readonly because: string;
}

/** A set's e1RM. High reps overstate strength, so past 12 to failure they count only when today's reps are as high. */
function strength(set: LiftedSet, aimToFailure: number): number {
  const rir = set.rpe === null ? 0 : 10 - set.rpe;
  const over = Math.max(0, set.reps + rir - Math.max(MAX_REPS_TO_FAILURE, aimToFailure));
  return epleyRir(set.load_lb, set.reps - Math.ceil(over), rir);
}

/** The set that shows the most strength, or null with none to read. */
export function bestSet(sets: readonly LiftedSet[], aimToFailure: number): { set: LiftedSet; e1rm: number } | null {
  const read = sets
    .filter((set) => set.load_lb > 0 && set.reps > 0)
    .map((set) => ({ set, e1rm: strength(set, aimToFailure) }));
  return read.length === 0 ? null : read.reduce((best, next) => (next.e1rm > best.e1rm ? next : best));
}

/** A lift whose load isn't the weight lifted: there is no weight to fit. */
function unloaded(kit: Kit): boolean {
  return kit.assisted === true || kit.loading_type === "bodyweight" || kit.loading_type === "time";
}

/** The load for the aim: lighter unless that is a big kit step, heavier rounded down. */
function loadFor(from: number, aim: number, kit: Kit): number {
  const to = { loadingType: kit.loading_type, gym: kit.gym ?? DEFAULT_GYM };
  return aim < from
    ? (lighterLoad(from, 1 - aim / from, to) ?? from)
    : Math.max(from, snapLoad(aim, { ...to, mode: "down" }));
}

/**
 * The load and reps that fit today's range, or null when the load already
 * does: at the top of the RPE range it lands within half a rep of the range.
 * Else it aims for the middle of the range from last time's best set, and
 * the reps are what that set predicts there, kept inside the range. Only for
 * lifts loaded in pounds: never bodyweight, holds or assisted lifts.
 */
export function fitToRange(input: RangeFitInput, kit: Kit): RangeFit | null {
  const { min, max } = input.target.reps;
  const rir = 10 - input.target.rpe_max;
  const middle = Math.ceil((min + max) / 2);
  const best = bestSet(input.last, middle + rir);
  if (unloaded(kit) || best === null || input.load_lb <= 0) {
    return null;
  }
  const repsAt = (load: number) => (30 * best.e1rm) / load - 30 - rir;
  const now = repsAt(input.load_lb);
  if (now >= min - TOLERANCE_REPS && now <= max + TOLERANCE_REPS) {
    return null;
  }
  const load = loadFor(input.load_lb, loadForReps(best.e1rm, middle, rir), kit);
  const range = min === max ? `${min}` : `${min}–${max}`;
  return {
    load_lb: load,
    reps: Math.min(max, Math.max(min, Math.floor(repsAt(load)))),
    because: clip(`Set for ${range} reps, from your ${loadText(best.set.load_lb)} × ${best.set.reps} last time.`),
  };
}
