// The week after a deload: on to the load the last session before it earned,
// or back to the load lifted then, with the reps past the top of the range
// the lift had already reached, so a lift climbing on reps or load doesn't
// give back the step it earned before the deload.
import { firstText, repsOf, tooFew } from "./bigStep.ts";
import { judgedSets, liftedLoad } from "./judged.ts";
import { plannedLoad } from "./targetLoad.ts";
import type { Exposure, FirstSets, NextTargetInput, NextTargetResult } from "./types.ts";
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

/** The judged sets of the last session before the deload; empty with none. */
function lastSets(input: NextTargetInput): Exposure["sets"] {
  const [last] = beforeDeload(input);
  return last === undefined ? [] : judgedSets(last, input.prescription.scheme ?? "straight");
}

/** Set 1 fell far short at the next load and every set was sent back down before the deload: the load to go back to. */
function sentBack(input: NextTargetInput, sets: Exposure["sets"], before: NextTargetResult | null): number | null {
  const { reps } = input.prescription;
  const heaviest = Math.max(...sets.map((s) => s.load_lb ?? 0));
  const heavy = sets.filter((s) => (s.load_lb ?? 0) === heaviest);
  const short = reps !== null && heavy.length < sets.length && tooFew(repsOf(heavy), reps);
  return short && before?.decision === "drop" ? before.load_lb : null;
}

/** "Deload done. Set 1 at 20, the rest at 15.": the lift goes on where it was. */
function stillSplit(before: NextTargetResult, first: FirstSets): NextTargetResult {
  const rest = loadText(before.load_lb ?? 0);
  const because = `Deload done. ${firstText(first.sets)} at ${loadText(first.load_lb)}, the rest at ${rest}.`;
  return { ...before, decision: "hold", because: clip(because) };
}

/** Whether `earned` is a step forward from the load lifted: heavier, or on an assisted lift less help. */
function isForward(earned: number | null, lifted: number, assisted: boolean): earned is number {
  return earned !== null && (assisted ? earned < lifted : earned > lifted);
}

/**
 * The week after a deload: on to the load the last session before it earned
 * (`before`, that session's own next target) when that is a step forward, else
 * back to the load lifted then, with the reps past the range it had reached;
 * null with no load to go back to.
 */
export function afterDeload(
  input: NextTargetInput,
  applied: NextTargetResult["rule_applied"],
  before: NextTargetResult | null,
): NextTargetResult | null {
  if (before?.first_sets !== undefined) {
    return stillSplit(before, before.first_sets);
  }
  const assisted = input.exercise.tracking === "assisted_reps";
  const sets = lastSets(input);
  const lifted = sets.length === 0 ? plannedLoad(input) : (sentBack(input, sets, before) ?? liftedLoad(sets, assisted));
  if (lifted === null) {
    return null;
  }
  const earned = before?.load_lb ?? null;
  const forward = isForward(earned, lifted, assisted);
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
