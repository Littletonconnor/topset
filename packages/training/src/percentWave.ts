// A lift written as a percent of the lifter's max, over a ramping program: the
// plan names the heaviest week, the last one before a deload. Each week before
// it is 5 points lighter with a rep more, and the deload week is 20 points
// lighter, so 85% for 3 runs 75, 80, 85 and then 65.
import { runOf } from "./blockRamp.ts";
import type { RampWeek } from "./blockRamp.ts";
import type { Range } from "./types.ts";

/** Points lighter for each week before the heaviest, and how many weeks that goes on for. */
const STEP_PCT = 5;
const MOST_STEPS = 3;
/** The deload week: this much under the heaviest, at the reps of the week that starts a run of three. */
const LIGHT_PCT = 20;
const LIGHT_REPS = 2;
/** The least a program can ask for, as the schema allows. */
const LEAST_PCT = 40;

export interface PercentSlot {
  readonly pct: number;
  readonly reps: Range | null;
  /** The last set goes past its reps while there are some left. */
  readonly amrap_last: boolean;
}

function lighter(slot: PercentSlot, points: number, moreReps: number): PercentSlot {
  return {
    pct: Math.max(Math.min(LEAST_PCT, slot.pct), slot.pct - points),
    reps: slot.reps === null ? null : { min: slot.reps.min + moreReps, max: slot.reps.max + moreReps },
    amrap_last: false,
  };
}

/** The slot as the week runs it. */
export function percentWeek(slot: PercentSlot, at: RampWeek): PercentSlot {
  const run = runOf(at);
  if (run === null) {
    return at.deloads.includes(at.week) ? lighter(slot, LIGHT_PCT, LIGHT_REPS) : slot;
  }
  const back = Math.min(MOST_STEPS, run.length - 1 - run.index);
  return back === 0 ? slot : lighter(slot, back * STEP_PCT, back);
}
