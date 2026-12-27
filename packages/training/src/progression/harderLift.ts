// A lift never opens lighter than a harder version of it shows the lifter can
// do: a push press, which the legs help, starts no lighter than the strict
// overhead press. Only pairs whose order is certain are here, and only the
// order is used: no ratio says how much heavier the easier lift should be.
import { loadForReps } from "../e1rm.ts";
import { snapLoad } from "../loads.ts";
import { DEFAULT_GYM } from "../types.ts";
import type { Range } from "../types.ts";
import { daysBetween } from "../weeks.ts";
import type { Kit } from "./inSession.ts";
import { bestSet } from "./rangeFit.ts";
import type { LiftedSet } from "./rangeFit.ts";
import { clip, loadText } from "./voice.ts";

/** Each lift's harder versions: the same movement and equipment with less help, a longer pause or a worse angle. */
export const HARDER_LIFTS: Readonly<Record<string, readonly string[]>> = {
  "push-press": ["overhead-press"],
  "dumbbell-push-press": ["standing-dumbbell-shoulder-press"],
  "barbell-bench-press": ["incline-barbell-bench-press", "paused-bench-press"],
  "dumbbell-bench-press": ["incline-dumbbell-bench-press"],
  "back-squat": ["front-squat", "paused-back-squat"],
  deadlift: ["paused-deadlift", "deficit-deadlift"],
};

/** How long a harder lift's last session says what the lifter can do now. */
const FRESH_DAYS = 28;
/** The lift's own sessions that can show it has been tried at the load. */
export const TRIED_SESSIONS = 12;

export interface HarderLift {
  readonly name: string;
  /** Its last session's day and working sets. */
  readonly local_date: string;
  readonly sets: readonly LiftedSet[];
}

export interface HarderLiftInput {
  /** The load the lift would open at on its own; null when it has none. */
  readonly load_lb: number | null;
  /** The heaviest load of each of its own recent sessions. */
  readonly tried: readonly number[];
  readonly harder: readonly HarderLift[];
  /** Today's rep range and the top of its RPE. */
  readonly target: { readonly reps: Range; readonly rpe_max: number };
  readonly today: string;
}

export interface HarderLiftStart {
  readonly load_lb: number;
  /** House voice, at most 80 characters. */
  readonly because: string;
  /** The harder lift and its set the load comes from. */
  readonly name: string;
  readonly from: { readonly load_lb: number; readonly reps: number };
}

/** The load one harder lift's last session is good for today: every rep of the range, and never more than was lifted. */
function startFrom(lift: HarderLift, input: HarderLiftInput, kit: Kit): HarderLiftStart | null {
  const rir = 10 - input.target.rpe_max;
  const { max } = input.target.reps;
  const best = bestSet(lift.sets, max + rir);
  if (best === null || daysBetween(lift.local_date, input.today) > FRESH_DAYS) {
    return null;
  }
  const aim = Math.min(best.set.load_lb, loadForReps(best.e1rm, max, rir));
  const load = snapLoad(aim, { loadingType: kit.loading_type, gym: kit.gym ?? DEFAULT_GYM, mode: "down" });
  const { load_lb: lifted, reps } = best.set;
  return {
    load_lb: load,
    because: clip(`${lift.name} is harder and you did ${loadText(lifted)} × ${reps}. Start at ${loadText(load)}.`),
    name: lift.name,
    from: { load_lb: lifted, reps },
  };
}

/**
 * The heavier load a lift opens at because a harder version of it was lifted
 * for as much in the last 4 weeks, or null when its own load is already as
 * heavy. The most any harder lift gives wins. Once the lift has been tried at
 * that load, its own sets decide, so a load that proved too heavy never comes back.
 */
export function startFromHarder(input: HarderLiftInput, kit: Kit): HarderLiftStart | null {
  const starts = input.harder.flatMap((lift) => startFrom(lift, input, kit) ?? []);
  const [first, ...rest] = starts;
  if (first === undefined) {
    return null;
  }
  const most = rest.reduce((top, next) => (next.load_lb > top.load_lb ? next : top), first);
  const settled = most.load_lb <= (input.load_lb ?? 0) || input.tried.some((load) => load >= most.load_lb);
  return settled ? null : most;
}
