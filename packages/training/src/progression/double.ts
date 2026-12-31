import { lighterLoad, snapLoad } from "../loads.ts";
import { DEFAULT_GYM } from "../types.ts";
import { onHeavy, onInRange, onTop } from "./effort.ts";
import { judgedSets, liftedLoad, outcome, result, rpeForTarget } from "./judged.ts";
import { onStall } from "./stall.ts";
import type { Judged, Outcome } from "./judged.ts";
import type { ExerciseInput } from "../types.ts";
import type { Exposure, NextTargetInput, NextTargetResult } from "./types.ts";
import { onSplit, stoppedInTurn } from "./oneSetUp.ts";
import { gainingReps, outOfReach } from "./reach.ts";
import { fewerHeavySets } from "./setsBack.ts";
import { clip, loadText, repCount, repList, times } from "./voice.ts";

/** Consecutive recent non-deload exposures that missed the bottom of the range at this load. */
function missStreak(input: NextTargetInput, load: number, assisted: boolean): number {
  const scheme = input.prescription.scheme ?? "straight";
  let streak = 0;
  for (const exposure of input.history) {
    if (exposure.deload === true) {
      continue;
    }
    const sets = judgedSets(exposure, scheme);
    if (sets.length === 0 || liftedLoad(sets, assisted) !== load) {
      break;
    }
    if (outcome(sets, input) !== "miss") {
      break;
    }
    streak += 1;
  }
  return streak;
}

function onShort(judged: Judged): NextTargetResult {
  const { load } = judged;
  const because = clip(`Same ${loadText(load)} next time, for every set.`);
  return result(judged, { load_lb: load, decision: "hold", because });
}

/** Misses in a row with no reps gained: fewer sets at the load, then the out-of-reach rule. Null when the load holds. */
function lighterSets(judged: Judged, streak: number): NextTargetResult | null {
  const fewer = streak >= 2 && !gainingReps(judged, streak) ? fewerHeavySets(judged) : null;
  return fewer ?? outOfReach(judged, streak);
}

/** The program's miss rule once it has run out of patience, else the out-of-reach rule; null when the load holds. */
function afterMisses(judged: Judged, streak: number): NextTargetResult | null {
  const { rule } = judged.input;
  const action = rule.kind === "double" ? (rule.miss_action ?? "hold") : "hold";
  const limit = rule.kind === "double" ? (rule.miss_limit ?? 2) : 2;
  const dropped = action !== "hold" && streak >= limit ? dropAfterMisses(judged, action, streak) : null;
  return dropped ?? lighterSets(judged, streak);
}

function onMiss(judged: Judged): NextTargetResult {
  const { input, load, assisted, hit } = judged;
  const min = input.prescription.reps?.min ?? 0;
  const streak = missStreak(input, load, assisted);
  const dropped = afterMisses(judged, streak);
  if (dropped !== null) {
    return dropped;
  }
  const because =
    streak >= 2
      ? `Under ${repCount(min)} ${times(streak)} at ${loadText(load)}. Holding ${loadText(load)}.`
      : `Hit ${hit}, under ${min}. Same ${loadText(load)} next time.`;
  return result(judged, { load_lb: load, decision: "hold", because: clip(because) });
}

/** Too many misses in a row: drop 5 or 10%, or add that much assistance. Null when the drop is a big kit step: the load holds. */
function dropAfterMisses(judged: Judged, action: "drop_5" | "drop_10", streak: number): NextTargetResult | null {
  const { input, load, assisted } = judged;
  const pct = action === "drop_5" ? 0.05 : 0.1;
  const gym = input.gym ?? DEFAULT_GYM;
  const loadingType = input.exercise.loading_type;
  const dropped = assisted
    ? snapLoad(load * (1 + pct), { loadingType, gym, mode: "up" })
    : lighterLoad(load, pct, { loadingType, gym });
  if (dropped === null) {
    return null;
  }
  const what = assisted ? `Assist up to ${loadText(dropped)}.` : `Dropping to ${loadText(dropped)}.`;
  const because = clip(
    `Under ${repCount(input.prescription.reps?.min ?? 0)} ${times(streak)} at ${loadText(load)}. ${what}`,
  );
  return result(judged, { load_lb: dropped, decision: "drop", because });
}

/** Whether a lift progresses linearly: a new lifter's barbell compound adds load every session it can. */
export function linearFor(
  experience: "new" | "intermediate" | "advanced" | null | undefined,
  exercise: Pick<ExerciseInput, "loading_type"> & { readonly mechanic?: "compound" | "isolation" },
): boolean {
  return experience === "new" && exercise.loading_type === "barbell" && exercise.mechanic === "compound";
}

/** Linear progression reads every set at the bottom of the range or better, at or under the RPE target, as the top. */
function linearOutcome(judgedOutcome: Outcome, input: NextTargetInput, sets: Judged["sets"]): Outcome {
  if (input.linear !== true || judgedOutcome !== "in_range") {
    return judgedOutcome;
  }
  const top = input.prescription.rpe?.max;
  return top === undefined || sets.every((s) => (rpeForTarget(s, input) ?? 0) <= top) ? "top" : judgedOutcome;
}

/** What the sessions before `history[0]` asked for, or null with none to read. */
function askedBefore(input: NextTargetInput): NextTargetResult | null {
  const [before, ...rest] = input.history.slice(1).filter((e) => e.deload !== true);
  if (before === undefined || judgedSets(before, input.prescription.scheme ?? "straight").length === 0) {
    return null;
  }
  return doubleProgression({ ...input, current_load_lb: null, history: [before, ...rest] }, before);
}

/** After a workout whose first sets were heavier, or were to be: the next step, or null when it wasn't one. */
function oneSetAtATime(judged: Judged): NextTargetResult | null {
  const { input, sets } = judged;
  const planned = input.current_load_lb ?? null;
  if (sets.some((s) => s.load_lb !== sets[0]?.load_lb)) {
    return onSplit(judged, planned ?? askedBefore(input)?.load_lb ?? null);
  }
  const cutShort = sets.length < input.prescription.sets && planned !== judged.load;
  return cutShort ? stoppedInTurn(judged, askedBefore(input)) : null;
}

/** Double progression for one slot, given that history[0] is a judged, non-deload exposure. */
export function doubleProgression(input: NextTargetInput, last: Exposure): NextTargetResult {
  const assisted = input.exercise.tracking === "assisted_reps";
  const sets = judgedSets(last, input.prescription.scheme ?? "straight");
  const judged: Judged = {
    input,
    sets,
    load: liftedLoad(sets, assisted),
    assisted,
    hit: repList(sets.map((s) => s.reps ?? 0)),
  };
  const split = oneSetAtATime(judged);
  if (split !== null) {
    return split;
  }
  const judgedOutcome = linearOutcome(outcome(sets, input), input, sets);
  const stalled = judgedOutcome === "top" || judgedOutcome === "short" ? null : onStall(judged);
  if (stalled !== null) {
    return stalled;
  }
  switch (judgedOutcome) {
    case "top": {
      return onTop(judged);
    }
    case "in_range": {
      return onInRange(judged);
    }
    case "heavy": {
      return onHeavy(judged);
    }
    case "short": {
      return onShort(judged);
    }
    case "miss": {
      return onMiss(judged);
    }
  }
}
