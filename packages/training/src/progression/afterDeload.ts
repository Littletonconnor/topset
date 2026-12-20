// The week after a deload: on to the load the last session before it earned,
// or back to the load lifted then, with the reps past the top of the range
// the lift had already reached, so a lift climbing on reps or load doesn't
// give back the step it earned before the deload.
import { judgedSets, liftedLoad } from "./judged.ts";
import { plannedLoad } from "./targetLoad.ts";
import type { Exposure, NextTargetInput, NextTargetResult } from "./types.ts";
import { clip, loadText } from "./voice.ts";

/**
 * What to say after a deload: back to the load before it, and to the reps
 * past the top of the range that every set had reached. A bodyweight lift
 * logged as reps has no load to name, only reps.
 */
function backFromDeload(input: NextTargetInput, load: number, sets: Exposure["sets"]): string {
  const top = input.prescription.reps?.max;
  const fewest = sets.length === 0 ? 0 : Math.min(...sets.map((s) => s.reps ?? 0));
  if (input.exercise.tracking === "reps" && load === 0 && top !== undefined) {
    return `Deload done. Aim for ${Math.max(fewest, top)} on every set.`;
  }
  const reps = top === undefined || fewest <= top ? "" : ` Aim for ${fewest} on every set.`;
  return `Deload done. Back to ${loadText(load)}.${reps}`;
}

/** The history from the last session before the deload that has sets to judge; empty with none. */
export function beforeDeload(input: NextTargetInput): NextTargetInput["history"] {
  const scheme = input.prescription.scheme ?? "straight";
  const index = input.history.findIndex((e) => e.deload !== true && judgedSets(e, scheme).length > 0);
  return index === -1 ? [] : input.history.slice(index);
}

/**
 * The week after a deload: on to the load the last session before it earned
 * (`earned`, that session's own next target) when that is a step forward, else
 * back to the load lifted then, with the reps past the range it had reached;
 * null with no load to go back to.
 */
export function afterDeload(
  input: NextTargetInput,
  applied: NextTargetResult["rule_applied"],
  earned: number | null,
): NextTargetResult | null {
  const assisted = input.exercise.tracking === "assisted_reps";
  const scheme = input.prescription.scheme ?? "straight";
  const before = input.history.find((e) => e.deload !== true && judgedSets(e, scheme).length > 0);
  const sets = before === undefined ? [] : judgedSets(before, scheme);
  const lifted = before === undefined ? plannedLoad(input) : liftedLoad(sets, assisted);
  if (lifted === null) {
    return null;
  }
  const forward = earned !== null && (assisted ? earned < lifted : earned > lifted);
  const load = forward ? earned : lifted;
  const because = forward
    ? `Deload done. On to ${loadText(load)}, as earned before it.`
    : backFromDeload(input, load, sets);
  return {
    load_lb: load,
    reps: input.prescription.reps,
    sets_delta: 0,
    decision: "hold",
    because: clip(because),
    rule_applied: applied,
  };
}
