import type { SetInput } from "./types.ts";

/** A logged set, and whether its weight looks mistyped and the lifter hasn't said yet. */
export type LoggedLoad = SetInput & { readonly load_in_doubt?: boolean };

const isWork = (set: SetInput): boolean => set.type === "working" || set.type === "failure";

/**
 * One lift's sets as the math reads them. A weight in doubt isn't known: its
 * set keeps the reps and effort and leaves the weight out, so it is never a
 * best and never moves the next target. When every working set is in doubt
 * nothing says what was lifted, so those sets are left out like warm-ups.
 */
export function countedSets(sets: readonly LoggedLoad[]): SetInput[] {
  const doubted = sets.filter((set) => set.load_in_doubt === true);
  const known = sets.some((set) => isWork(set) && set.load_in_doubt !== true);
  return doubted.length === 0
    ? [...sets]
    : sets.map((set) => {
        if (set.load_in_doubt !== true) {
          return set;
        }
        return known ? { ...set, load_lb: null } : { ...set, load_lb: null, type: "warmup" };
      });
}
