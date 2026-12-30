// What a bar can be loaded to with the plates a gym has.
import type { GymInput } from "./types.ts";

/** The most any suggested load weighs. */
export const MAX_LB = 2000;
const barbellCache = new Map<string, readonly number[]>();

type BarGym = Pick<GymInput, "bar_lb" | "plates_lb" | "bar_is">;

/**
 * Every barbell total this gym can load: the bar plus matching plates on each
 * side, any number of each plate size. A landmine takes single plates on its
 * one end. Under a bar whose weight is only the usual one, the smallest pair's
 * steps go on down. Built once per plate set, then cached.
 */
export function barbellLoads(gym: BarGym, quarter = 0.25): readonly number[] {
  const key = `${gym.bar_lb}|${gym.bar_is ?? "own"}|${quarter}|${gym.plates_lb.toSorted((a, b) => a - b).join(",")}`;
  const hit = barbellCache.get(key);
  if (hit !== undefined) {
    return hit;
  }
  const loads = platedLoads(gym, quarter);
  const all = gym.bar_is === "usual" ? [...lighterThanBar(gym), ...loads] : loads;
  barbellCache.set(key, all);
  return all;
}

/** The loads under a bar that may weigh less than usual, lightest first. */
function lighterThanBar(gym: BarGym): number[] {
  const step = smallestPairLb(gym);
  const count = Math.max(0, Math.ceil(gym.bar_lb / step - 1e-6) - 1);
  return Array.from({ length: count }, (_, i) => gym.bar_lb - (count - i) * step);
}

/** The least a bar goes up by: a pair of the smallest plates, or one of them on a landmine. */
export function smallestPairLb(gym: BarGym): number {
  const plates = gym.plates_lb.filter((p) => p > 0);
  return (gym.bar_is === "one_end" ? 1 : 2) * (plates.length === 0 ? 2.5 : Math.min(...plates));
}

/** The bar plus every weight of plates its ends can hold, lightest first. An empty landmine is no load. */
function platedLoads(gym: BarGym, quarter: number): number[] {
  const ends = gym.bar_is === "one_end" ? 1 : 2;
  // Work in quarter units per side so 1.25 lb and 1.25 kg plates stay exact.
  const plates = gym.plates_lb.map((p) => Math.round(p / quarter)).filter((p) => p > 0);
  const maxSide = Math.floor((MAX_LB - gym.bar_lb) / ends / quarter);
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
    if (ok === 1 && (side > 0 || gym.bar_is !== "one_end")) {
      loads.push(gym.bar_lb + side * ends * quarter);
    }
  }
  return loads;
}
