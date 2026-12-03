import { DEFAULT_STEPS, type GymInput, type LoadingType, type StepsInput } from "./types.ts";

export type SnapMode = "nearest" | "down" | "up";

const MAX_LB = 2000;
const barbellCache = new Map<string, readonly number[]>();

/**
 * Every barbell total this gym can load: the bar plus matching plates on each
 * side, any number of each plate size. Built once per plate set, then cached.
 */
export function barbellLoads(gym: Pick<GymInput, "bar_lb" | "plates_lb">): readonly number[] {
  const key = `${gym.bar_lb}|${gym.plates_lb.toSorted((a, b) => a - b).join(",")}`;
  const hit = barbellCache.get(key);
  if (hit !== undefined) return hit;
  // Work in quarter pounds per side so 1.25 lb plates stay exact.
  const plates = gym.plates_lb.map((p) => Math.round(p * 4)).filter((p) => p > 0);
  const maxSide = Math.floor(((MAX_LB - gym.bar_lb) / 2) * 4);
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
  reachable.forEach((ok, side) => {
    if (ok === 1) loads.push(gym.bar_lb + (side * 2) / 4);
  });
  barbellCache.set(key, loads);
  return loads;
}

function pick(options: readonly number[], target: number, mode: SnapMode): number {
  // First option at or above the target.
  let lo = 0;
  let hi = options.length;
  while (lo < hi) {
    const mid = (lo + hi) >> 1;
    if ((options[mid] ?? Infinity) < target) lo = mid + 1;
    else hi = mid;
  }
  const above = options[lo];
  const below = options[lo - 1];
  if (above === target) return target;
  if (above === undefined) return below ?? target;
  if (below === undefined) return above;
  if (mode === "down") return below;
  if (mode === "up") return above;
  // Nearest; a tie goes down, the safer miss.
  return target - below <= above - target ? below : above;
}

function stepped(target: number, base: number, step: number, min: number, max: number, mode: SnapMode): number {
  const k = (target - base) / step;
  const rounded = mode === "down" ? Math.floor(k + 1e-9) : mode === "up" ? Math.ceil(k - 1e-9) : Math.round(k - 1e-9);
  return Math.min(max, Math.max(min, base + rounded * step));
}

/**
 * Snap a load to something this gym can actually load.
 * Barbell: bar + plate pairs. Dumbbell: the rack's steps (per hand).
 * Machine and cable: the stack step. Bodyweight: added load in the smallest plate.
 */
export function snapLoad(target: number, loadingType: LoadingType, gym: GymInput, mode: SnapMode = "nearest"): number {
  switch (loadingType) {
    case "barbell":
      return pick(barbellLoads(gym), Math.max(target, gym.bar_lb), mode);
    case "dumbbell": {
      const { min_lb, max_lb, step_lb } = gym.dumbbells;
      return stepped(target, min_lb, step_lb, min_lb, max_lb, mode);
    }
    case "machine":
    case "cable":
      return stepped(target, 0, gym.machine_step_lb, 0, MAX_LB, mode);
    case "bodyweight": {
      const smallest = Math.min(...gym.plates_lb.filter((p) => p > 0), 5);
      return stepped(target, 0, smallest, 0, MAX_LB, mode);
    }
    case "time":
      return target;
  }
}

/** "Next weight up": the prescription's own step, else Settings.steps_lb for the loading type. */
export function stepFor(
  loadingType: LoadingType,
  steps: StepsInput = DEFAULT_STEPS,
  prescriptionStepLb: number | null = null,
): number {
  if (prescriptionStepLb !== null && prescriptionStepLb > 0) return prescriptionStepLb;
  switch (loadingType) {
    case "barbell":
      return steps.barbell;
    case "dumbbell":
      return steps.dumbbell;
    case "machine":
      return steps.machine;
    case "cable":
      return steps.cable;
    case "bodyweight":
      return steps.barbell;
    case "time":
      return 0;
  }
}
