import { timeText } from "../measures.ts";
import { doubleProgression } from "./double.ts";
import { isMeasured, measuredTarget } from "./measured.ts";
import { judgedSets, liftedLoad } from "./judged.ts";
import { snapLoad } from "../loads.ts";
import { DEFAULT_GYM } from "../types.ts";
import { e1rmLoad, plannedLoad } from "./targetLoad.ts";
import { AI_FALLBACK_DAYS } from "./types.ts";
import type { NextTargetInput, NextTargetResult, ProgressionRule } from "./types.ts";
import { clip, loadText } from "./voice.ts";

type Applied = NextTargetResult["rule_applied"];

function firstTime(input: NextTargetInput, applied: Applied): NextTargetResult {
  const reps = input.prescription.reps;
  const base = { reps, sets_delta: 0, decision: "first_time" as const, rule_applied: applied };
  // New to this slot, but the lift has an e1RM from elsewhere: say where the load comes from.
  const fromE1rm = e1rmLoad(input);
  const load = fromE1rm ?? plannedLoad(input);
  if (load !== null) {
    const start = fromE1rm === null ? "First time." : `e1RM ${loadText(input.e1rm_lb ?? 0)}.`;
    return { ...base, load_lb: load, because: clip(`${start} Start at ${loadText(load)}.`) };
  }
  const effort = input.prescription.rpe?.max ?? 8;
  const count = reps?.max ?? 8;
  return { ...base, load_lb: null, because: clip(`First time. Pick a weight for ${count} reps at RPE ${effort}.`) };
}

function fixed(input: NextTargetInput, lifted: number): NextTargetResult {
  const load = plannedLoad(input) ?? lifted;
  return {
    load_lb: load,
    reps: input.prescription.reps,
    sets_delta: 0,
    decision: "hold",
    because: clip(`Fixed weight: ${loadText(load)} again.`),
    rule_applied: "fixed",
  };
}

/** What was lifted last time, and the load the e1RM now asks for. */
interface Loads {
  readonly lifted: number;
  readonly load: number;
}

function autoregulated(input: NextTargetInput, { lifted, load }: Loads, applied: Applied): NextTargetResult {
  let decision: "add_load" | "drop" | "hold" = "hold";
  if (load > lifted) {
    decision = "add_load";
  } else if (load < lifted) {
    decision = "drop";
  }
  const how =
    input.prescription.target.kind === "pct_e1rm"
      ? `${input.prescription.target.pct}% is ${loadText(load)}`
      : `${loadText(load)} should land your RPE`;
  return {
    load_lb: load,
    reps: input.prescription.reps,
    sets_delta: 0,
    decision,
    because: clip(`e1RM ${loadText(input.e1rm_lb ?? 0)}. ${how}.`),
    rule_applied: applied,
  };
}

function byRule(rule: ProgressionRule, input: NextTargetInput, lifted: number): NextTargetResult {
  const last = input.history[0];
  switch (rule.kind) {
    case "fixed": {
      return fixed(input, lifted);
    }
    case "double": {
      return last === undefined ? firstTime(input, "double") : doubleProgression({ ...input, rule }, last);
    }
    case "ai": {
      const quiet = input.ai_quiet_days ?? null;
      if (quiet === null || quiet >= AI_FALLBACK_DAYS) {
        return byRule(rule.fallback === "fixed" ? { kind: "fixed" } : { kind: "double" }, input, lifted);
      }
      const load = plannedLoad(input) ?? lifted;
      const who = input.ai_name ?? "your AI";
      return {
        load_lb: load,
        reps: input.prescription.reps,
        sets_delta: 0,
        decision: "hold",
        because: clip(`${loadText(load)} until ${who} sends this week's update.`),
        rule_applied: "ai",
      };
    }
  }
}

/** The week after a deload: back to the last load lifted before it. */
function afterDeload(input: NextTargetInput, applied: Applied): NextTargetResult {
  const assisted = input.exercise.tracking === "assisted_reps";
  const scheme = input.prescription.scheme ?? "straight";
  const before = input.history.find((e) => e.deload !== true && judgedSets(e, scheme).length > 0);
  const load = before === undefined ? plannedLoad(input) : liftedLoad(judgedSets(before, scheme), assisted);
  if (load === null) {
    return firstTime(input, applied);
  }
  return {
    load_lb: load,
    reps: input.prescription.reps,
    sets_delta: 0,
    decision: "hold",
    because: clip(`Deload done. Back to ${loadText(load)}.`),
    rule_applied: applied,
  };
}

/** A time or distance target the rules cannot judge (it does not match the exercise): the same again, or null. */
function plannedMeasure(input: NextTargetInput, applied: Applied): NextTargetResult | null {
  const { target, reps } = input.prescription;
  let what: string;
  if (target.kind === "time") {
    what = timeText(target.seconds);
  } else if (target.kind === "distance") {
    what = `${Math.round(target.meters)} m`;
  } else {
    return null;
  }
  return {
    load_lb: null,
    reps,
    sets_delta: 0,
    decision: "hold",
    because: clip(`Same ${what} next time.`),
    rule_applied: applied,
  };
}

/** Holds, carries and cardio: their own rules, or the plan again when the target does not fit them. */
function timeOrDistance(input: NextTargetInput, applied: Applied): NextTargetResult | null {
  const measured = isMeasured(input.exercise.tracking) ? measuredTarget(input) : null;
  return measured ?? plannedMeasure(input, applied);
}

function baseTarget(input: NextTargetInput): NextTargetResult {
  const applied: Applied = input.rule.kind;
  const measured = timeOrDistance(input, applied);
  if (measured !== null) {
    return measured;
  }
  const last = input.history[0];
  if (last?.deload === true) {
    return afterDeload(input, applied);
  }
  const assisted = input.exercise.tracking === "assisted_reps";
  const scheme = input.prescription.scheme ?? "straight";
  const judged = last === undefined ? [] : judgedSets(last, scheme);
  if (judged.length === 0) {
    return firstTime(input, applied);
  }
  const lifted = liftedLoad(judged, assisted);
  const fromE1rm = input.rule.kind === "fixed" ? null : e1rmLoad(input);
  if (fromE1rm !== null) {
    return autoregulated(input, { lifted, load: fromE1rm }, applied);
  }
  return byRule(input.rule, input, lifted);
}

/**
 * NextTarget for one slot after a session: the program's ProgressionRule
 * applied to what was lifted, snapped to what the gym can load, with the
 * deload on top when the coming week is a deload week.
 */
export function nextTarget(input: NextTargetInput): NextTargetResult {
  const result = baseTarget(input);
  const deload = input.deload_next ?? null;
  if (deload === null) {
    return result;
  }
  // Lighter means less load, or more assistance on an assisted lift.
  const assisted = input.exercise.tracking === "assisted_reps";
  const factor = assisted ? 1 - deload.load_pct / 100 : 1 + deload.load_pct / 100;
  const load =
    result.load_lb === null
      ? null
      : snapLoad(result.load_lb * factor, {
          loadingType: input.exercise.loading_type,
          gym: input.gym ?? DEFAULT_GYM,
          mode: assisted ? "up" : "down",
        });
  const fewer =
    deload.sets_delta === 0 ? "" : ` and ${-deload.sets_delta} ${deload.sets_delta === -1 ? "set" : "sets"} fewer`;
  const shown = load === null ? "lighter" : loadText(load);
  return {
    ...result,
    load_lb: load,
    sets_delta: deload.sets_delta,
    decision: "deload",
    because: clip(`Deload week: ${shown}${fewer}.`),
  };
}
