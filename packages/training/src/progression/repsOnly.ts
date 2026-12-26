// A bodyweight lift logged as reps alone (push-ups, pull-ups) at the top of
// its range: more reps, and adding weight once the reps run well past it.
import { result } from "./judged.ts";
import { setToGrow } from "./oneMoreRep.ts";
import type { Judged } from "./judged.ts";
import type { NextTargetResult } from "./types.ts";
import { clip } from "./voice.ts";

/** Reps past the top on every set at which a reps-only lift leads with adding weight. */
const WELL_PAST_REPS = 5;

/**
 * A bodyweight lift logged as reps alone (push-ups, pull-ups): the top of the
 * range earns more reps, never a load the lifter didn't choose to add.
 */
export function onTopRepsOnly(judged: Judged): NextTargetResult {
  const fewest = Math.min(...judged.sets.map((s) => s.reps ?? 0));
  const max = judged.input.prescription.reps?.max ?? fewest;
  const set = setToGrow(judged.sets);
  const because =
    fewest >= max + WELL_PAST_REPS
      ? `Hit ${judged.hit}, well past ${max}. Add weight next time, or aim for ${fewest + 1}.`
      : `Hit ${judged.hit}. Next, one more rep on set ${set + 1}, or add weight.`;
  return { ...result(judged, { load_lb: judged.load, decision: "add_reps", because: clip(because) }), one_more: set };
}
