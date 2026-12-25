import { snapLoad } from "../loads.ts";
import { DEFAULT_GYM } from "../types.ts";
import type { NextTargetInput, NextTargetResult } from "./types.ts";
import { clip, loadText } from "./voice.ts";

/** A percent of a max the lifter has set: that, whatever the last session was. The max moves, not the weight. */
export function percentOfMax(
  input: NextTargetInput,
  applied: NextTargetResult["rule_applied"],
): NextTargetResult | null {
  const { target, reps } = input.prescription;
  const max = target.kind === "pct_e1rm" ? (target.max_lb ?? null) : null;
  if (target.kind !== "pct_e1rm" || max === null) {
    return null;
  }
  const load = snapLoad((max * target.pct) / 100, {
    loadingType: input.exercise.loading_type,
    gym: input.gym ?? DEFAULT_GYM,
    mode: "down",
  });
  return {
    load_lb: load,
    reps,
    sets_delta: 0,
    decision: input.history.length === 0 ? "first_time" : "hold",
    because: clip(`${target.pct}% of your ${loadText(max)} max.`),
    rule_applied: applied,
  };
}
