// A load that is too much for every set, on kit with no small step down: the
// first sets that hold it stay, or every set goes to the load the others were
// eased to.
import { snapLoad, stepFor } from "../loads.ts";
import { DEFAULT_GYM } from "../types.ts";
import { firstText, isBig, repsOf, startingReps, tooFew, turn, turnReps, withUnit } from "./bigStep.ts";
import { result } from "./judged.ts";
import type { Judged } from "./judged.ts";
import type { NextTargetResult } from "./types.ts";
import { clip, loadText, repList } from "./voice.ts";

/** Reps under the range that say a load is too heavy for every set. */
const FAR_SHORT = 3;

/** The load one step down. */
function stepDown({ input, load }: Judged): number {
  const { loading_type } = input.exercise;
  const step = stepFor(loading_type, input.steps, input.prescription.step_lb ?? null);
  return snapLoad(load - step, { loadingType: loading_type, gym: input.gym ?? DEFAULT_GYM, mode: "down" });
}

/** The first sets that hold the load stay on it and the rest go a big step down. Null when set 1 can't hold it. */
function keepFirstSets(judged: Judged): NextTargetResult | null {
  const { load, hit, sets, assisted } = judged;
  const reps = turnReps(judged);
  const down = stepDown(judged);
  if (reps === null || assisted || !isBig(down, load)) {
    return null;
  }
  const got = repsOf(sets);
  // A rep or two short, reps do the work where they are.
  if ((got[0] ?? 0) < startingReps(reps).min || Math.min(...got) > reps.min - FAR_SHORT) {
    return null;
  }
  const count = Math.max(
    1,
    got.findIndex((r) => r < reps.min),
  );
  const stay = `${firstText(count)} stay${count === 1 ? "s" : ""} at ${withUnit(load)}`;
  const because = `Hit ${hit}. ${stay}, the rest go to ${loadText(down)}.`;
  return turn(judged, reps, { count, up: load, load: down, decision: "drop", because });
}

/** Set 1 fell far short and the others were eased: every set goes to the load they were eased to. */
function backToEased(judged: Judged): NextTargetResult | null {
  const { input, sets, load, assisted } = judged;
  const { reps } = input.prescription;
  const heavy = repsOf(sets.filter((s) => (s.load_lb ?? 0) === load));
  const eased = sets.find((s) => (s.load_lb ?? 0) < load)?.load_lb ?? null;
  if (assisted || reps === null || eased === null || !tooFew(heavy, reps)) {
    return null;
  }
  const said = `${firstText(heavy.length)} got ${repList(heavy)} at ${withUnit(load)}, twice running.`;
  return result(judged, { load_lb: eased, decision: "drop", because: clip(`${said} Back to ${loadText(eased)}.`) });
}

/** Misses in a row at one load with no reps gained: fewer sets on it, or none. Null when the load holds. */
export function fewerHeavySets(judged: Judged): NextTargetResult | null {
  return keepFirstSets(judged) ?? backToEased(judged);
}
