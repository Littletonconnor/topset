// A lift whose working sets go at different weights in one workout, as 5/3/1
// does. The heaviest set stands for the lift: progression judges it and moves
// it, and the other sets keep their place under it.
import { snapLoad } from "./loads.ts";
import type { LoadingType, GymInput, Range } from "./types.ts";

/** One working set: its reps, and its weight as a percent of the max or in pounds. */
export interface SetDose {
  readonly reps: Range;
  readonly pct?: number | undefined;
  readonly load_lb?: number | undefined;
}

/** The least a program can ask for, as the schema allows. */
const LEAST_PCT = 40;

const weightOf = (set: SetDose): number => set.pct ?? set.load_lb ?? 0;

/** The set that asks for the most weight; the later one when two do. */
export function heaviestSet(sets: readonly SetDose[]): SetDose | null {
  return sets.reduce<SetDose | null>((top, set) => (top === null || weightOf(set) >= weightOf(top) ? set : top), null);
}

/** The sets at another count: the lightest go first, and a set added repeats the last. */
export function resizedSets(sets: readonly SetDose[], count: number): SetDose[] {
  const kept = [...sets];
  while (kept.length > Math.max(count, 1)) {
    const least = Math.min(...kept.map(weightOf));
    kept.splice(
      kept.findIndex((set) => weightOf(set) === least),
      1,
    );
  }
  const last = kept.at(-1);
  return last === undefined ? kept : [...kept, ...Array.from({ length: count - kept.length }, () => last)];
}

/** Every set moved by the same points of the max and the same reps, for a lighter week of a ramping program. */
export function shiftedSets(sets: readonly SetDose[], points: number, moreReps: number): SetDose[] {
  return sets.map((set) => ({
    reps: { min: set.reps.min + moreReps, max: set.reps.max + moreReps },
    ...(set.pct === undefined ? {} : { pct: Math.max(Math.min(LEAST_PCT, set.pct), set.pct + points) }),
  }));
}

/** What turns the sets into weights: the heaviest set's weight today, and what the gym can load. */
export interface SetWeights {
  readonly top_lb: number;
  readonly loading_type: LoadingType;
  readonly gym: GymInput;
  /** The max a percent is of, when today's weights come straight from it. */
  readonly max_lb?: number | null;
}

/**
 * Each set's weight today. Percents come from the max, rounded down like any
 * percent. Otherwise the heaviest set takes `top_lb` and the others follow it:
 * up by the same pounds, so all of them go up together, and down by the same
 * share, so a much lighter day keeps the sets in proportion.
 */
export function setLoads(sets: readonly SetDose[], weights: SetWeights): number[] {
  const { top_lb, loading_type: loadingType, gym, max_lb: max } = weights;
  const top = heaviestSet(sets);
  const planned = top === null ? 0 : weightOf(top);
  return sets.map((set) => {
    if (max !== undefined && max !== null && set.pct !== undefined) {
      return snapLoad((max * set.pct) / 100, { loadingType, gym, mode: "down" });
    }
    const own = weightOf(set);
    if (own === planned) {
      return top_lb;
    }
    const isAhead = set.load_lb !== undefined && top_lb >= planned;
    return Math.min(
      top_lb,
      snapLoad(isAhead ? own + top_lb - planned : (own / planned) * top_lb, { loadingType, gym }),
    );
  });
}
