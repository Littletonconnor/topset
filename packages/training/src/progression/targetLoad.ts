// The load a prescription asks for, before progression adjusts it, and when
// an AI's planned load holds.
import { loadForReps } from "../e1rm.ts";
import { snapLoad } from "../loads.ts";
import { rirFromRpe, isRpe } from "../rpe.ts";
import { DEFAULT_GYM } from "../types.ts";
import { AI_FALLBACK_DAYS } from "./types.ts";
import type { NextTargetInput } from "./types.ts";

/** The load the plan names: the current load, a fixed load, the added load on a bodyweight lift, or an assisted lift's help. */
export function plannedLoad(input: NextTargetInput): number | null {
  const { target } = input.prescription;
  if (input.current_load_lb !== undefined && input.current_load_lb !== null) {
    return input.current_load_lb;
  }
  if (target.kind === "load") {
    return target.load_lb;
  }
  if (target.kind === "bodyweight") {
    return target.added_lb ?? 0;
  }
  if (target.kind === "assisted") {
    return target.assist_lb;
  }
  return null;
}

/** The load an e1RM-based target asks for: pct of e1RM, or the load that lands the low end of the reps at the top RPE. */
export function e1rmLoad(input: NextTargetInput): number | null {
  const e1rm = input.e1rm_lb ?? null;
  const raw = e1rm === null ? null : rawE1rmLoad(input, e1rm);
  return raw === null
    ? null
    : snapLoad(raw, { loadingType: input.exercise.loading_type, gym: input.gym ?? DEFAULT_GYM, mode: "down" });
}

function rawE1rmLoad(input: NextTargetInput, e1rm: number): number | null {
  const { target, reps, rpe } = input.prescription;
  if (target.kind === "pct_e1rm") {
    return (e1rm * target.pct) / 100;
  }
  if (target.kind !== "rpe") {
    return null;
  }
  const top = rpe?.max ?? 8;
  return loadForReps(e1rm, reps?.min ?? 5, isRpe(top) ? rirFromRpe(top) : 2);
}

/** The ai rule's fallback runs after 10 quiet days, and while the lift finds its weight: the rules ramp it. */
export function aiFallsBack(input: NextTargetInput): boolean {
  const quiet = input.ai_quiet_days ?? null;
  return quiet === null || quiet >= AI_FALLBACK_DAYS || (input.calibration_state ?? "calibrated") !== "calibrated";
}
