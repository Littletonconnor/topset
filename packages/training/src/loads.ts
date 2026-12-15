import { DEFAULT_STEPS } from "./types.ts";
import type { GymInput, LoadingType, StepsInput } from "./types.ts";
import { gymQuarterLb } from "./units.ts";

export type SnapMode = "nearest" | "down" | "up";

const MAX_LB = 2000;
const barbellCache = new Map<string, readonly number[]>();

/**
 * Every barbell total this gym can load: the bar plus matching plates on each
 * side, any number of each plate size. Built once per plate set, then cached.
 */
export function barbellLoads(gym: Pick<GymInput, "bar_lb" | "plates_lb">, quarter = 0.25): readonly number[] {
  const key = `${gym.bar_lb}|${quarter}|${gym.plates_lb.toSorted((a, b) => a - b).join(",")}`;
  const hit = barbellCache.get(key);
  if (hit !== undefined) {
    return hit;
  }
  // Work in quarter units per side so 1.25 lb and 1.25 kg plates stay exact.
  const plates = gym.plates_lb.map((p) => Math.round(p / quarter)).filter((p) => p > 0);
  const maxSide = Math.floor((MAX_LB - gym.bar_lb) / 2 / quarter);
  const reachable = new Uint8Array(maxSide + 1);
  reachable[0] = 1;
  for (let side = 1; side <= maxSide; side += 1) {
    for (const plate of plates) {
      if (plate <= side && reachable[side - plate] === 1) {
        reachable[side] = 1;
        break;
      }
    }
  }
  const loads: number[] = [];
  for (const [side, ok] of reachable.entries()) {
    if (ok === 1) {
      loads.push(gym.bar_lb + side * 2 * quarter);
    }
  }
  barbellCache.set(key, loads);
  return loads;
}

/** Index of the first option at or above the target (binary search). */
function firstAtOrAbove(options: readonly number[], target: number): number {
  let lo = 0;
  let hi = options.length;
  while (lo < hi) {
    const mid = (lo + hi) >> 1;
    if ((options[mid] ?? Infinity) < target) {
      lo = mid + 1;
    } else {
      hi = mid;
    }
  }
  return lo;
}

function pick(options: readonly number[], target: number, mode: SnapMode): number {
  const lo = firstAtOrAbove(options, target);
  const above = options[lo];
  const below = options[lo - 1];
  if (above === target) {
    return target;
  }
  if (above === undefined) {
    return below ?? target;
  }
  if (below === undefined) {
    return above;
  }
  if (mode === "down") {
    return below;
  }
  if (mode === "up") {
    return above;
  }
  // Nearest; a tie goes down, the safer miss.
  return target - below <= above - target ? below : above;
}

/** Loads on a fixed grid: base + n × step, kept within min and max. */
interface Grid {
  readonly base: number;
  readonly step: number;
  readonly min: number;
  readonly max: number;
}

function stepped(target: number, { base, step, min, max }: Grid, mode: SnapMode): number {
  const k = (target - base) / step;
  let rounded = Math.round(k - 1e-9);
  if (mode === "down") {
    rounded = Math.floor(k + 1e-9);
  } else if (mode === "up") {
    rounded = Math.ceil(k - 1e-9);
  }
  return Math.min(max, Math.max(min, base + rounded * step));
}

/**
 * Snap a load to something this gym can actually load.
 * Barbell: bar + plate pairs. Dumbbell: the rack's steps (per hand).
 * Machine and cable: the stack step. Bodyweight: added load in the smallest plate.
 */
export interface SnapTo {
  readonly loadingType: LoadingType;
  readonly gym: GymInput;
  /** Defaults to nearest. */
  readonly mode?: SnapMode;
}

export function snapLoad(target: number, { loadingType, gym, mode = "nearest" }: SnapTo): number {
  switch (loadingType) {
    case "barbell": {
      return pick(barbellLoads(gym, gymQuarterLb(gym)), Math.max(target, gym.bar_lb), mode);
    }
    case "dumbbell": {
      const { min_lb, max_lb, step_lb } = gym.dumbbells;
      return stepped(target, { base: min_lb, step: step_lb, min: min_lb, max: max_lb }, mode);
    }
    case "machine":
    case "cable": {
      return stepped(target, { base: 0, step: gym.machine_step_lb, min: 0, max: MAX_LB }, mode);
    }
    case "bodyweight": {
      const smallest = Math.min(...gym.plates_lb.filter((p) => p > 0), 5);
      return stepped(target, { base: 0, step: smallest, min: 0, max: MAX_LB }, mode);
    }
    case "time": {
      return target;
    }
  }
}

/** A drop that rounds down past this share, and past twice the share asked for, is a big kit step. */
const MAX_ROUNDED_DROP = 0.2;

/**
 * The load `share` lighter, rounded down to the gym. Null when that rounds to
 * no change, or to a big step down (10 to 5 lb dumbbells: half the load for
 * a 5% drop): the load holds there and reps do the work, so it never cycles
 * between two dumbbells.
 */
export function lighterLoad(load: number, share: number, to: Omit<SnapTo, "mode">): number | null {
  const dropped = snapLoad(load * (1 - share), { ...to, mode: "down" });
  const limit = load * Math.max(2 * share, MAX_ROUNDED_DROP) + 1e-9;
  return dropped < load && load - dropped <= limit ? dropped : null;
}

/** "Next weight up": the prescription's own step, else Settings.steps_lb for the loading type. */
export function stepFor(
  loadingType: LoadingType,
  steps: StepsInput = DEFAULT_STEPS,
  prescriptionStepLb: number | null = null,
): number {
  if (prescriptionStepLb !== null && prescriptionStepLb > 0) {
    return prescriptionStepLb;
  }
  switch (loadingType) {
    case "barbell": {
      return steps.barbell;
    }
    case "dumbbell": {
      return steps.dumbbell;
    }
    case "machine": {
      return steps.machine;
    }
    case "cable": {
      return steps.cable;
    }
    case "bodyweight": {
      return steps.barbell;
    }
    case "time": {
      return 0;
    }
  }
}
