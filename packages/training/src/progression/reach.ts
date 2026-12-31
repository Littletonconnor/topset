// Loads out of reach. Three misses in a row with no reps gained, where a
// stall can't bring the load down (an assisted lift, or a dumbbell whose next
// one down is a big step), bring it down anyway; and a big step that missed
// before waits for more reps the next time.
import { lighterLoad, snapLoad } from "../loads.ts";
import { DEFAULT_GYM } from "../types.ts";
import { judgedSets, liftedLoad, outcome, result } from "./judged.ts";
import type { Judged } from "./judged.ts";
import type { NextTargetResult } from "./types.ts";
import { clip, loadText, repCount, times } from "./voice.ts";

/** Misses in a row at one load, with no reps gained across them, before the load comes down whatever the rule. */
export const OUT_OF_REACH_MISSES = 3;
/** A best set this many reps under the range is far out of reach: worth a big kit step down. */
const FAR_SHORT = 3;

/** The judged sets of the last `count` non-deload sessions at this load, newest first. */
function recentAtLoad(judged: Judged, count: number): (readonly number[])[] {
  const scheme = judged.input.prescription.scheme ?? "straight";
  return judged.input.history
    .filter((e) => e.deload !== true)
    .slice(0, count)
    .map((e) => judgedSets(e, scheme))
    .filter((sets) => sets.length > 0 && liftedLoad(sets, judged.assisted) === judged.load)
    .map((sets) => sets.map((s) => s.reps ?? 0));
}

/** Whether the newest of the last `streak` sessions at this load has more reps than the oldest: still climbing. */
export function gainingReps(judged: Judged, streak: number): boolean {
  const totals = recentAtLoad(judged, streak).map((reps) => reps.reduce((sum, r) => sum + r, 0));
  return (totals[0] ?? 0) > (totals.at(-1) ?? 0);
}

/** More help on an assisted lift, or the next load down on coarse kit when far short. Null when the load holds. */
function lighterForReach(judged: Judged, pct: number, far: boolean): number | null {
  const { input, load, assisted } = judged;
  const to = { loadingType: input.exercise.loading_type, gym: input.gym ?? DEFAULT_GYM };
  if (assisted) {
    const helped = snapLoad(Math.max(load * (1 + pct), load + 0.01), { ...to, mode: "up" });
    return helped > load ? helped : null;
  }
  // A fine step down is the stalls' to take, on the program's own miss rule.
  if (!far || load <= 0 || lighterLoad(load, pct, to) !== null) {
    return null;
  }
  const down = snapLoad(load * (1 - pct), { ...to, mode: "down" });
  return down < load ? down : null;
}

/**
 * Three misses in a row with no reps gained, where stalls can't help: an assisted lift takes 5% more help (10%
 * when 2 or more reps short), and on coarse kit (15 to 10 lb dumbbells) the load steps down once the best set is
 * 3 or more reps under the range, however big the step, since grinding misses builds nothing. With nothing
 * lighter, an easier variation is suggested. Null when the load holds.
 */
export function outOfReach(judged: Judged, streak: number): NextTargetResult | null {
  if (streak < OUT_OF_REACH_MISSES || gainingReps(judged, streak)) {
    return null;
  }
  const { input, load, assisted } = judged;
  const min = input.prescription.reps?.min ?? 0;
  const hit = judged.sets.map((s) => s.reps ?? 0);
  const pct = min - Math.min(...hit) >= 2 ? 0.1 : 0.05;
  const far = min - Math.max(...hit) >= FAR_SHORT;
  const down = lighterForReach(judged, pct, far);
  const under = `Under ${repCount(min)} ${times(streak)} at ${loadText(load)}.`;
  if (down !== null) {
    const what = assisted ? `Assist up to ${loadText(down)}.` : `Dropping to ${loadText(down)}.`;
    return result(judged, { load_lb: down, decision: "drop", because: clip(`${under} ${what}`) });
  }
  return lightest(judged, pct, far)
    ? result(judged, {
        load_lb: load,
        decision: "hold",
        because: clip(`${under} It's the lightest: an easier variation fits better.`),
      })
    : null;
}

/** Far short at the lightest load the kit has, where neither stalls nor a step down can help. */
function lightest(judged: Judged, pct: number, far: boolean): boolean {
  const { input, load, assisted } = judged;
  const to = { loadingType: input.exercise.loading_type, gym: input.gym ?? DEFAULT_GYM };
  return !assisted && far && lighterLoad(load, pct, to) === null;
}

/** Whether an earlier try at `up`, among the sessions Topset reads, missed the bottom of the range. */
export function triedBefore(judged: Judged, up: number): boolean {
  const { input, assisted } = judged;
  const scheme = input.prescription.scheme ?? "straight";
  return input.history.some((exposure) => {
    const sets = exposure.deload === true ? [] : judgedSets(exposure, scheme);
    return sets.length > 0 && liftedLoad(sets, assisted) === up && outcome(sets, input) === "miss";
  });
}
