import { loadForReps } from "../e1rm.ts";
import { snapLoad } from "../loads.ts";
import { rirFromRpe, isRpe } from "../rpe.ts";
import { DEFAULT_GYM } from "../types.ts";
import { doubleProgression, judgedSets, liftedLoad } from "./double.ts";
import { AI_FALLBACK_DAYS, type NextTargetInput, type NextTargetResult, type ProgressionRule } from "./types.ts";
import { clip, lb } from "./voice.ts";

type Applied = NextTargetResult["rule_applied"];

function plannedLoad(input: NextTargetInput): number | null {
  const { target } = input.prescription;
  if (input.current_load_lb !== undefined && input.current_load_lb !== null) return input.current_load_lb;
  if (target.kind === "load") return target.load_lb;
  if (target.kind === "bodyweight") return target.added_lb ?? 0;
  return null;
}

/** The load an e1RM-based target asks for: pct of e1RM, or the load that lands the low end of the reps at the top RPE. */
function e1rmLoad(input: NextTargetInput): number | null {
  const e1rm = input.e1rm_lb ?? null;
  const raw = e1rm === null ? null : rawE1rmLoad(input, e1rm);
  return raw === null
    ? null
    : snapLoad(raw, { loadingType: input.exercise.loading_type, gym: input.gym ?? DEFAULT_GYM, mode: "down" });
}

function rawE1rmLoad(input: NextTargetInput, e1rm: number): number | null {
  const { target, reps, rpe } = input.prescription;
  if (target.kind === "pct_e1rm") return (e1rm * target.pct) / 100;
  if (target.kind !== "rpe") return null;
  const top = rpe?.max ?? 8;
  return loadForReps(e1rm, reps?.min ?? 5, isRpe(top) ? rirFromRpe(top) : 2);
}

function firstTime(input: NextTargetInput, applied: Applied): NextTargetResult {
  const reps = input.prescription.reps;
  const load = e1rmLoad(input) ?? plannedLoad(input);
  const base = { reps, sets_delta: 0, decision: "first_time" as const, rule_applied: applied };
  if (load !== null) return { ...base, load_lb: load, because: clip(`First time. Start at ${lb(load)}.`) };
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
    because: clip(`Fixed weight: ${lb(load)} again.`),
    rule_applied: "fixed",
  };
}

/** What was lifted last time, and the load the e1RM now asks for. */
interface Loads {
  readonly lifted: number;
  readonly load: number;
}

function autoregulated(input: NextTargetInput, { lifted, load }: Loads, applied: Applied): NextTargetResult {
  const decision = load > lifted ? "add_load" : load < lifted ? "drop" : "hold";
  const how =
    input.prescription.target.kind === "pct_e1rm"
      ? `${input.prescription.target.pct}% is ${lb(load)}`
      : `${lb(load)} should land your RPE`;
  return {
    load_lb: load,
    reps: input.prescription.reps,
    sets_delta: 0,
    decision,
    because: clip(`e1RM ${lb(input.e1rm_lb ?? 0)}. ${how}.`),
    rule_applied: applied,
  };
}

function byRule(rule: ProgressionRule, input: NextTargetInput, lifted: number): NextTargetResult {
  const last = input.history[0];
  switch (rule.kind) {
    case "fixed":
      return fixed(input, lifted);
    case "double":
      return last === undefined ? firstTime(input, "double") : doubleProgression({ ...input, rule }, last);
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
        because: clip(`${lb(load)} until ${who} sends this week's update.`),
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
  if (load === null) return firstTime(input, applied);
  return {
    load_lb: load,
    reps: input.prescription.reps,
    sets_delta: 0,
    decision: "hold",
    because: clip(`Deload done. Back to ${lb(load)}.`),
    rule_applied: applied,
  };
}

function baseTarget(input: NextTargetInput): NextTargetResult {
  const { target, reps } = input.prescription;
  const applied: Applied = input.rule.kind;
  if (target.kind === "time") {
    return {
      load_lb: null,
      reps,
      sets_delta: 0,
      decision: "hold",
      because: clip(`Same ${target.seconds} s next time.`),
      rule_applied: applied,
    };
  }
  const last = input.history[0];
  if (last?.deload === true) return afterDeload(input, applied);
  const assisted = input.exercise.tracking === "assisted_reps";
  const scheme = input.prescription.scheme ?? "straight";
  const judged = last === undefined ? [] : judgedSets(last, scheme);
  if (judged.length === 0) return firstTime(input, applied);
  const lifted = liftedLoad(judged, assisted);
  const fromE1rm = input.rule.kind === "fixed" ? null : e1rmLoad(input);
  if (fromE1rm !== null) return autoregulated(input, { lifted, load: fromE1rm }, applied);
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
  if (deload === null) return result;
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
  const shown = load === null ? "lighter" : lb(load);
  return {
    ...result,
    load_lb: load,
    sets_delta: deload.sets_delta,
    decision: "deload",
    because: clip(`Deload week: ${shown}${fewer}.`),
  };
}
