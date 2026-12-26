// Reps that grow one set at a time: 6, 6, 6 goes to 7, 6, 6, then 7, 7, 6.
import type { SetInput } from "../types.ts";
import { isBig, repsOf } from "./bigStep.ts";
import { nextLoadUp, result, rpeForTarget } from "./judged.ts";
import type { Judged } from "./judged.ts";
import type { NextTargetResult } from "./types.ts";
import { clip } from "./voice.ts";

/** The set to add a rep to, from 0: the first one behind the best, else set 1. */
export function setToGrow(sets: readonly SetInput[]): number {
  const reps = repsOf(sets);
  const best = Math.max(...reps);
  return Math.max(
    0,
    reps.findIndex((r) => r < best),
  );
}

/** A lift done for reps alone, or one whose next load is a big step. */
function growsByReps({ input, load, assisted }: Judged): boolean {
  if (input.exercise.tracking === "reps" && load === 0) {
    return true;
  }
  const up = assisted || load <= 0 ? null : nextLoadUp(load, input, false);
  return up !== null && isBig(load, up);
}

/** Whether every set was rated easier than the target: they have more than one rep to add. */
function feltEasy({ input, sets }: Judged): boolean {
  const target = input.prescription.rpe?.max ?? null;
  const rated = sets.map((s) => (s.rpe === null ? null : rpeForTarget(s, input)));
  return target !== null && rated.every((rpe) => rpe !== null && rpe < target);
}

/** One more rep, on one set. Null when the lift adds its reps to every set. */
export function oneMoreRep(judged: Judged): NextTargetResult | null {
  const { input, load, sets, hit } = judged;
  const several = input.prescription.scheme !== "top_backoff" && sets.length > 1;
  const same = sets.every((s) => s.load_lb === sets[0]?.load_lb);
  if (!several || !same || !growsByReps(judged) || feltEasy(judged)) {
    return null;
  }
  const set = setToGrow(sets);
  const because = clip(`Hit ${hit}. Next, one more rep on set ${set + 1}.`);
  return { ...result(judged, { load_lb: load, decision: "add_reps", because }), one_more: set };
}
