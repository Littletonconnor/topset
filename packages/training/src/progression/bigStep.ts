// What the one-set-at-a-time rules share: when a lift's next load is a big
// step, what a set on it aims for, and the words for the sets that take it.
import type { Range, SetInput } from "../types.ts";
import { displayUnit } from "../units.ts";
import { result } from "./judged.ts";
import type { Judged } from "./judged.ts";
import type { FirstSets, NextTargetResult } from "./types.ts";
import { clip, loadText } from "./voice.ts";

/** A step over this share of the load is a big one. */
const BIG_STEP = 0.1;
/** Reps under where a set may start on the new load at which it goes back down. */
const TOO_FEW = 2;

/** Whether the next load is a big step up. On an assisted lift any less help is worth taking a set at a time. */
export function isBig(from: number, to: number, assisted = false): boolean {
  return from > 0 && (assisted ? to < from : (to - from) / from > BIG_STEP);
}

/** The rep range of a lift that can move one set at a time: several sets, of a load not added to the body. Else null. */
export function turnReps({ input, sets }: Judged): Range | null {
  const { prescription, exercise, linear } = input;
  const several = prescription.scheme !== "top_backoff";
  const together = linear === true || exercise.loading_type === "bodyweight" || sets.length < 2;
  return several && !together ? prescription.reps : null;
}

/** What a set on the new load aims for, from just over half the bottom of the range: 5 to 8 when the range is 8 to 12. */
export function startingReps(reps: Range): Range {
  return { min: Math.floor(reps.min / 2) + 1, max: reps.min };
}

/** Whether sets on a new load fell so far short that every set goes back down. */
export function tooFew(got: readonly number[], reps: Range): boolean {
  return Math.max(...got) < startingReps(reps).min - TOO_FEW;
}

export function repsOf(sets: readonly SetInput[]): number[] {
  return sets.map((s) => s.reps ?? 0);
}

/** "20 lb", in the lifter's unit. */
export function withUnit(load: number): string {
  return `${loadText(load)} ${displayUnit()}`;
}

/** "Set 1", "Sets 1 and 2", "Sets 1 to 3". */
export function firstText(count: number): string {
  if (count === 1) {
    return "Set 1";
  }
  return count === 2 ? "Sets 1 and 2" : `Sets 1 to ${count}`;
}

/** The next target with its first `count` sets at `up` and the others at `load`. */
export interface Turn extends Pick<NextTargetResult, "decision" | "because"> {
  readonly count: number;
  readonly up: number;
  readonly load: number;
}

export function turn(judged: Judged, reps: Range, { count, up, load, decision, because }: Turn): NextTargetResult {
  const first: FirstSets = { sets: count, load_lb: up, reps: startingReps(reps) };
  return { ...result(judged, { load_lb: load, decision, because: clip(because) }), first_sets: first };
}

/** "Hit 15, 15, 15. Set 1 goes to 20 lb, the rest stay at 15." On an assisted lift, set 1 takes less help. */
export function firstGoes(judged: Judged, reps: Range, up: number): NextTargetResult {
  const { load, hit, assisted } = judged;
  const goes = assisted ? `takes ${withUnit(up)} of help` : `goes to ${withUnit(up)}`;
  const because = `Hit ${hit}. Set 1 ${goes}, the rest stay at ${loadText(load)}.`;
  return turn(judged, reps, { count: 1, up, load, decision: "add_load", because });
}
