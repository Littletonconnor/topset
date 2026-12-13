import { snapLoad, stepFor } from "../loads.ts";
import { DEFAULT_GYM } from "../types.ts";
import type { SetInput } from "../types.ts";
import type { Exposure, NextTargetInput, NextTargetResult } from "./types.ts";
import { displayUnit } from "../units.ts";
import { clip, loadText, repList } from "./voice.ts";

/** The sets double progression judges: work sets, or just the top set for top + back-off. */
export function judgedSets(exposure: Exposure, scheme: "straight" | "top_backoff"): SetInput[] {
  const work = exposure.sets.filter((s) => (s.type === "working" || s.type === "failure") && s.reps !== null);
  if (scheme === "straight" || work.length === 0) {
    return work;
  }
  const top = work.reduce((a, b) => ((b.load_lb ?? 0) > (a.load_lb ?? 0) ? b : a));
  return [top];
}

/** The load lifted. For assisted sets that is the least assistance used (the hardest set). */
export function liftedLoad(sets: readonly SetInput[], assisted: boolean): number {
  const loads = sets.map((s) => s.load_lb ?? 0);
  return assisted ? Math.min(...loads) : Math.max(...loads);
}

/** top: every set at the top of the range, effort in range. heavy: top reps but above the RPE range. */
type Outcome = "top" | "heavy" | "in_range" | "short" | "miss";

function outcome(sets: readonly SetInput[], input: NextTargetInput): Outcome {
  const { reps, rpe, sets: planned, scheme } = input.prescription;
  if (reps === null || sets.length === 0) {
    return "short";
  }
  if (sets.some((s) => (s.reps ?? 0) < reps.min)) {
    return "miss";
  }
  if (scheme !== "top_backoff" && sets.length < planned) {
    return "short";
  }
  if (!sets.every((s) => (s.reps ?? 0) >= reps.max)) {
    return "in_range";
  }
  const effortOk = rpe === null || sets.every((s) => s.rpe === null || s.rpe <= rpe.max);
  return effortOk ? "top" : "heavy";
}

function times(n: number): string {
  return n === 2 ? "twice" : `${n} times`;
}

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

/** The next load up that this gym can load, or null when there is none (top of the rack). */
function nextLoadUp(load: number, input: NextTargetInput, assisted: boolean): number | null {
  const gym = input.gym ?? DEFAULT_GYM;
  const { loading_type } = input.exercise;
  const step = stepFor(loading_type, input.steps, input.prescription.step_lb ?? null);
  if (assisted) {
    const next = Math.max(0, snapLoad(load - step, { loadingType: loading_type, gym }));
    return next < load ? next : null;
  }
  let next = snapLoad(load + step, { loadingType: loading_type, gym });
  if (next <= load) {
    next = snapLoad(load + step, { loadingType: loading_type, gym, mode: "up" });
  }
  return next > load ? next : null;
}

/** What the last exposure showed, shared by every outcome below. */
interface Judged {
  readonly input: NextTargetInput;
  readonly sets: readonly SetInput[];
  readonly load: number;
  readonly assisted: boolean;
  /** The reps hit, as the voice writes them: "8, 8, 7". */
  readonly hit: string;
}

function result(judged: Judged, fields: Pick<NextTargetResult, "load_lb" | "decision" | "because">): NextTargetResult {
  return { reps: judged.input.prescription.reps, sets_delta: 0, rule_applied: "double", ...fields };
}

function onTop(judged: Judged): NextTargetResult {
  const { input, load, assisted, hit } = judged;
  if (repsOnly(judged)) {
    const more = Math.min(...judged.sets.map((s) => s.reps ?? 0)) + 1;
    const because = clip(`Hit ${hit}. Aim for ${more} on every set, or add weight when you want it.`);
    return result(judged, { load_lb: load, decision: "add_reps", because });
  }
  const up = nextLoadUp(load, input, assisted);
  if (up === null) {
    const because = clip(`Hit ${hit}. ${loadText(load)} is the heaviest here, so hold.`);
    return result(judged, { load_lb: load, decision: "hold", because });
  }
  const change = assisted ? `Assist down to ${loadText(up)}.` : `Adding ${loadText(up - load)} ${displayUnit()}.`;
  return result(judged, { load_lb: up, decision: "add_load", because: clip(`Hit ${hit}. ${change}`) });
}

/**
 * A bodyweight lift logged as reps alone (push-ups, pull-ups): the top of the
 * range earns more reps, never a load the lifter didn't choose to add.
 */
function repsOnly(judged: Judged): boolean {
  return judged.input.exercise.tracking === "reps" && judged.load === 0;
}

function onInRange(judged: Judged): NextTargetResult {
  const reps = judged.input.prescription.reps;
  const goal = reps === null ? "" : ` Aim for ${reps.max} on every set.`;
  return result(judged, { load_lb: judged.load, decision: "add_reps", because: clip(`Hit ${judged.hit}.${goal}`) });
}

function onHeavy(judged: Judged): NextTargetResult {
  const { input, sets, load, hit } = judged;
  const top = input.prescription.rpe?.max ?? 10;
  const felt = Math.max(...sets.map((s) => s.rpe ?? 0));
  const because = clip(`Hit ${hit} at RPE ${felt}. Same ${loadText(load)} until it's RPE ${top}.`);
  return result(judged, { load_lb: load, decision: "hold", because });
}

function onShort(judged: Judged): NextTargetResult {
  const { input, sets, load } = judged;
  const because = clip(`Did ${sets.length} of ${input.prescription.sets} sets. Same ${loadText(load)} next time.`);
  return result(judged, { load_lb: load, decision: "hold", because });
}

function onMiss(judged: Judged): NextTargetResult {
  const { input, load, assisted, hit } = judged;
  const rule = input.rule.kind === "double" ? input.rule : { kind: "double" as const };
  const min = input.prescription.reps?.min ?? 0;
  const streak = missStreak(input, load, assisted);
  const action = rule.miss_action ?? "hold";
  if (action !== "hold" && streak >= (rule.miss_limit ?? 2)) {
    return dropAfterMisses(judged, action, streak);
  }
  const because =
    streak >= 2
      ? `Under ${min} ${times(streak)} at ${loadText(load)}. Holding ${loadText(load)}.`
      : `Hit ${hit}, under ${min}. Same ${loadText(load)} next time.`;
  return result(judged, { load_lb: load, decision: "hold", because: clip(because) });
}

/** Too many misses in a row: drop 5 or 10%, or add that much assistance. */
function dropAfterMisses(judged: Judged, action: "drop_5" | "drop_10", streak: number): NextTargetResult {
  const { input, load, assisted } = judged;
  const pct = action === "drop_5" ? 0.05 : 0.1;
  const target = assisted ? load * (1 + pct) : load * (1 - pct);
  const gym = input.gym ?? DEFAULT_GYM;
  const dropped = snapLoad(target, { loadingType: input.exercise.loading_type, gym, mode: assisted ? "up" : "down" });
  const what = assisted ? `Assist up to ${loadText(dropped)}.` : `Dropping to ${loadText(dropped)}.`;
  const because = clip(`Under ${input.prescription.reps?.min ?? 0} ${times(streak)} at ${loadText(load)}. ${what}`);
  return result(judged, { load_lb: dropped, decision: "drop", because });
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
  switch (outcome(sets, input)) {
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
