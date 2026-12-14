// Next targets for exercises measured in time or distance: holds, weighted
// holds, carries and cardio. Double progression on the measure: climb through
// the range, then add load where the type has one. Cardio repeats last time.
import { distanceText, setSeconds, timeText } from "../measures.ts";
import type { DistanceUnit } from "../measures.ts";
import { displayUnit } from "../units.ts";
import type { Range, SetInput, Tracking } from "../types.ts";
import { nextLoadUp, ratedRpe } from "./judged.ts";
import type { NextTargetInput, NextTargetResult } from "./types.ts";
import { clip, loadText } from "./voice.ts";

/** A hold climbs this many seconds a session until it reaches the top of its range. */
export const HOLD_STEP_S = 5;

type Measure = "seconds" | "distance_m";

interface Plan {
  readonly measure: Measure;
  readonly range: Range;
  readonly load_lb: number | null;
}

/** What one judgement reads: the input, its plan, the sets judged and the distance scale. */
interface Context {
  readonly input: NextTargetInput;
  readonly plan: Plan;
  readonly sets: readonly SetInput[];
  readonly scale: DistanceUnit;
}

/** True for the types this file plans: everything measured in time or distance. */
export function isMeasured(tracking: Tracking): boolean {
  return (
    tracking === "time" || tracking === "weight_time" || tracking === "weight_distance" || tracking === "distance_time"
  );
}

function planOf(input: NextTargetInput): Plan | null {
  const { target } = input.prescription;
  const { tracking } = input.exercise;
  if (target.kind === "time" && tracking !== "weight_distance") {
    const max = Math.max(target.seconds, target.max_seconds ?? target.seconds);
    return { measure: "seconds", range: { min: target.seconds, max }, load_lb: target.load_lb ?? null };
  }
  if (target.kind === "distance" && (tracking === "weight_distance" || tracking === "distance_time")) {
    const max = Math.max(target.meters, target.max_meters ?? target.meters);
    return { measure: "distance_m", range: { min: target.meters, max }, load_lb: target.load_lb ?? null };
  }
  return null;
}

function valueOf(set: SetInput, measure: Measure, tracking: Tracking): number | null {
  return measure === "seconds" ? setSeconds(set, tracking) : (set.distance_m ?? null);
}

function words(value: number, measure: Measure, scale: DistanceUnit): string {
  return measure === "seconds" ? timeText(value) : distanceText(value, scale);
}

function cardioSeconds(set: SetInput): number {
  return setSeconds(set, "distance_time") ?? Number.POSITIVE_INFINITY;
}

/** The result's shared fields, with the measure's next range and the load. */
function base(c: Context, range: Range, load: number | null): Omit<NextTargetResult, "decision" | "because"> {
  const { rule } = c.input;
  return {
    load_lb: load,
    reps: c.input.prescription.reps,
    [c.plan.measure]: range,
    sets_delta: 0,
    rule_applied: rule.kind === "ai" ? (rule.fallback ?? "double") : rule.kind,
  };
}

/** Cardio: the next target repeats last time's farthest piece, and the fastest at that distance. */
function cardio(c: Context): NextTargetResult {
  const best = c.sets.reduce((a, b) => {
    const [da, db] = [a.distance_m ?? 0, b.distance_m ?? 0];
    return db > da || (db === da && cardioSeconds(b) < cardioSeconds(a)) ? b : a;
  });
  const metres = best.distance_m ?? null;
  const time = setSeconds(best, "distance_time");
  const result = base(c, c.plan.range, c.plan.load_lb);
  if (metres !== null && metres > 0) {
    const beat = time === null ? "" : ` Beat ${timeText(time)}.`;
    return {
      ...result,
      distance_m: { min: metres, max: metres },
      seconds: time === null ? null : { min: time, max: time },
      decision: "hold",
      because: clip(`Same ${distanceText(metres, c.scale)} next time.${beat}`),
    };
  }
  const held = time ?? c.plan.range.min;
  const seconds = { min: held, max: held };
  return { ...result, distance_m: null, seconds, decision: "hold", because: clip(`Same ${timeText(held)} next time.`) };
}

/** At the top of the range on every set: add load where there is one, else hold at the top. */
function atTop(c: Context, load: number | null, verb: string): NextTargetResult {
  const { range, measure } = c.plan;
  const top = words(range.max, measure, c.scale);
  const effort = c.input.prescription.rpe;
  if (effort !== null && c.sets.some((s) => (ratedRpe(s) ?? 0) > effort.max)) {
    const because = `${verb} ${top} above RPE ${effort.max}. Same next time.`;
    return { ...base(c, range, load), decision: "hold", because: clip(because) };
  }
  const up = load === null ? null : nextLoadUp(load, c.input, false);
  if (up !== null && load !== null) {
    const because = `${verb} ${top} on every set. Adding ${loadText(up - load)} ${displayUnit()}.`;
    return { ...base(c, range, up), decision: "add_load", because: clip(because) };
  }
  const harder = measure === "seconds" ? "Try a harder hold." : "Add weight next time.";
  const because = `${verb} ${top} on every set. ${harder}`;
  return { ...base(c, { min: range.max, max: range.max }, load), decision: "hold", because: clip(because) };
}

/** Holds and carries: climb through the range, then add load where there is one. */
function climb(c: Context): NextTargetResult {
  const { measure, range } = c.plan;
  const { tracking } = c.input.exercise;
  const values = c.sets.map((s) => valueOf(s, measure, tracking) ?? 0);
  const lowest = Math.min(...values);
  const loads = c.sets.map((s) => s.load_lb).filter((l): l is number => l !== null);
  const fromSets = loads.length === 0 ? c.plan.load_lb : Math.max(...loads);
  const load = tracking === "time" ? null : fromSets;
  const verb = measure === "seconds" ? "Held" : "Carried";
  if (lowest >= range.max) {
    return atTop(c, load, verb);
  }
  const held = values.map((v) => words(v, measure, c.scale)).join(", ");
  if (lowest < range.min) {
    const because = `${verb} ${held}, under ${words(range.min, measure, c.scale)}. Same next time.`;
    return { ...base(c, range, load), decision: "hold", because: clip(because) };
  }
  const step = measure === "seconds" ? HOLD_STEP_S : Math.max(1, (range.max - range.min) / 2);
  const next = Math.min(range.max, lowest + step);
  const because = `${verb} ${held}. Aim for ${words(next, measure, c.scale)}.`;
  const decision = measure === "seconds" ? "add_time" : "add_distance";
  return { ...base(c, { min: next, max: range.max }, load), decision, because: clip(because) };
}

/** A fixed rule, or no sets to judge: the plan as written. */
function asPlanned(c: Context): NextTargetResult {
  const first = c.sets.length === 0 && c.input.rule.kind !== "fixed";
  const what = words(c.plan.range.min, c.plan.measure, c.scale);
  const because = first ? `First time. Aim for ${what}.` : `Fixed: ${what} again.`;
  return { ...base(c, c.plan.range, c.plan.load_lb), decision: first ? "first_time" : "hold", because: clip(because) };
}

/** The next target for a measured exercise, or null when its target is not a time or distance. */
export function measuredTarget(input: NextTargetInput): NextTargetResult | null {
  const plan = planOf(input);
  if (plan === null) {
    return null;
  }
  const { tracking } = input.exercise;
  const last = input.history.find((e) => e.deload !== true);
  const sets = (last?.sets ?? []).filter(
    (s) => (s.type === "working" || s.type === "failure") && (valueOf(s, plan.measure, tracking) ?? 0) > 0,
  );
  const c: Context = { input, plan, sets, scale: input.exercise.distance_unit ?? "short" };
  if (input.rule.kind === "fixed" || sets.length === 0) {
    return asPlanned(c);
  }
  return tracking === "distance_time" ? cardio(c) : climb(c);
}
