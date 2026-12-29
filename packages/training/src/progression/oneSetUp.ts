// Small lifts, one set at a time. A lateral raise that goes from 15 to 20 lb
// jumps by a third, too much for every set at once. So set 1 goes up as soon
// as its reps say it can, the others stay, and each set follows once the ones
// before it reach the bottom of the range at the new load.
import { correctedRpe } from "../ratingOffset.ts";
import type { Range, SetInput } from "../types.ts";
import { firstGoes, firstText, isBig, repsOf, startingReps, tooFew, turn, turnReps, withUnit } from "./bigStep.ts";
import { atThisLoad, judgedSets, nextLoadUp, ratedRpe, result, rpeForTarget } from "./judged.ts";
import type { Judged } from "./judged.ts";
import type { NextTargetResult } from "./types.ts";
import { clip, loadText, repList } from "./voice.ts";

/** Reps past the top of the range that send set 1 up whatever its rating, and the extra ones for each try that failed. */
const REPS_FIRST = 3;
const REPS_AFTER_TRY = 2;
/** More reps than this say little about a heavier load, so set 1 tries it again. */
const MOST_REPS = 25;
/** Workouts in a row at the top of the range, too hard for a step, before set 1 of an assisted lift takes it. */
const HELD_SESSIONS = 3;
/** A dumbbell step over this share of the load points the lifter to their gym's dumbbell steps. */
const HUGE_STEP = 0.25;

/** The reps a set of today's load says the lifter has at `up`, keeping the target's reps in reserve. */
function repsAt(judged: Judged, set: SetInput, up: number): number {
  const reserve = 10 - (judged.input.prescription.rpe?.max ?? 8);
  const rated = ratedRpe(set);
  const left = rated === null ? reserve : 10 - correctedRpe(rated, judged.input.rating_offset ?? 0);
  const toFailure = ((30 + (set.reps ?? 0) + left) * judged.load) / up - 30;
  return Math.floor(toFailure + 1e-9) - reserve;
}

/** How many workouts, among those Topset reads, tried `up` and fell far short there. */
function failedTries(judged: Judged, up: number, reps: Range): number {
  const tries = judged.input.history.filter((exposure) => {
    const sets = exposure.deload === true ? [] : judgedSets(exposure, "straight");
    const heavy = repsOf(sets.filter((s) => s.load_lb === up));
    return heavy.length > 0 && tooFew(heavy, reps);
  });
  return tries.length;
}

/** "Hit 12, 12, 12. Aim for 15 on set 1 to try 20 lb.", with a word on the dumbbell steps when it fits whole. */
function aimText(judged: Judged, aim: number, up: number): string {
  const goal = `Hit ${judged.hit}. Aim for ${aim} on set 1 to try ${withUnit(up)}`;
  const huge = judged.input.exercise.loading_type === "dumbbell" && (up - judged.load) / judged.load > HUGE_STEP;
  const hinted = `${goal}, or check your dumbbell steps.`;
  return huge && clip(hinted) === hinted ? hinted : clip(`${goal}.`);
}

/**
 * Every set at the top of the range and the next load a big step away: set 1
 * takes it once its reps say it can, and until then the reps climb. Null when
 * the step is small, or the lift moves all its sets together.
 */
export function firstSetUp(judged: Judged, up: number): NextTargetResult | null {
  const { load, sets, assisted } = judged;
  const reps = turnReps(judged);
  const [first] = sets;
  if (assisted || reps === null || first === undefined || !isBig(load, up)) {
    return null;
  }
  if (sets.every((set) => repsAt(judged, set, up) >= reps.min)) {
    return null;
  }
  const tries = failedTries(judged, up, reps);
  const aim = Math.max(reps.max + 1, Math.min(MOST_REPS, reps.max + REPS_FIRST + REPS_AFTER_TRY * tries));
  const says = tries === 0 && repsAt(judged, first, up) >= startingReps(reps).min;
  if (says || (first.reps ?? 0) >= aim) {
    return firstGoes(judged, reps, up);
  }
  const next = result(judged, { load_lb: load, decision: "add_reps", because: aimText(judged, aim, up) });
  return { ...next, one_more: 0 };
}

/** A workout with its first sets one step above the rest: how many, and both loads. */
interface Split {
  readonly count: number;
  readonly load: number;
  readonly up: number;
}

function splitOf({ sets, assisted, input }: Judged): Split | null {
  const loads = sets.map((s) => s.load_lb ?? 0);
  const up = loads[0] ?? 0;
  const load = loads.at(-1) ?? 0;
  const count = loads.findIndex((l) => l !== up);
  const twoLoads = count > 0 && loads.slice(count).every((l) => l === load);
  return twoLoads && isBig(load, up, assisted) && nextLoadUp(load, input, assisted) === up ? { count, load, up } : null;
}

/** Whether the first sets were rated a point or more under the target: the others can follow at once. */
function withRoom(judged: Judged, count: number): boolean {
  const top = judged.input.prescription.rpe?.max ?? null;
  const rated = judged.sets.slice(0, count).map((s) => rpeForTarget(s, judged.input));
  return top !== null && rated.every((rpe) => rpe !== null && rpe < top);
}

/** The first sets reached the bottom of the range: the next one follows, or every set does. */
function nextFollows(judged: Judged, reps: Range, { split, said }: { split: Split; said: string }): NextTargetResult {
  const { count, up } = split;
  if (count + 1 >= judged.input.prescription.sets || withRoom(judged, count)) {
    return result(judged, { load_lb: up, decision: "add_load", because: clip(`${said} Now every set.`) });
  }
  const because = `${said} Set ${count + 1} goes up too.`;
  return turn(judged, reps, { ...split, count: count + 1, decision: "add_load", because });
}

/** "at 20 lb", or "with 20 lb of help" on an assisted lift. */
function atText(judged: Judged, up: number): string {
  return judged.assisted ? `with ${withUnit(up)} of help` : `at ${withUnit(up)}`;
}

/** "Set 1 got 6 at 20 lb." */
function gotText(judged: Judged, got: readonly number[], up: number): string {
  return `${firstText(got.length)} got ${repList(got)} ${atText(judged, up)}.`;
}

/** The first sets fell far short: every set goes back to the load the others held. */
function backDown(judged: Judged, load: number, said: string): NextTargetResult {
  const because = clip(`${said} Back to ${loadText(load)} on every set to build reps.`);
  return result(judged, { load_lb: load, decision: "drop", because });
}

/**
 * After a workout that was to have its first sets heavier and stopped before
 * the lighter ones: the same sets again, never every set at the heavier load.
 * Null when it wasn't one. `asked` is what the workouts before it asked for.
 */
export function stoppedInTurn(judged: Judged, asked: NextTargetResult | null): NextTargetResult | null {
  const reps = judged.input.prescription.reps;
  const first = asked?.first_sets;
  const load = asked?.load_lb ?? null;
  if (reps === null || first === undefined || load === null) {
    return null;
  }
  const up = first.load_lb;
  if (judged.sets.length > first.sets || judged.load !== up) {
    return null;
  }
  const got = repsOf(judged.sets);
  if (tooFew(got, reps)) {
    return backDown(judged, load, gotText(judged, got, up));
  }
  const sets = `${firstText(first.sets).toLowerCase()} ${atText(judged, up)}`;
  const because = `Same again: ${sets}, the rest at ${loadText(load)}.`;
  return turn(judged, reps, { count: first.sets, up, load, decision: "hold", because });
}

/**
 * After a workout with its first sets heavier: the next set follows, they
 * stay, or they come back down. Null when it wasn't one: `planned`, the load
 * the lift was set to, was the heavier load and the later sets were eased.
 */
export function onSplit(judged: Judged, planned: number | null): NextTargetResult | null {
  const reps = turnReps(judged);
  const split = reps === null ? null : splitOf(judged);
  if (reps === null || split === null || split.up === planned) {
    return null;
  }
  const { count, load, up } = split;
  const got = repsOf(judged.sets.slice(0, count));
  const said = gotText(judged, got, up);
  if (tooFew(got, reps)) {
    return backDown(judged, load, said);
  }
  if (got.every((r) => r >= reps.min)) {
    return nextFollows(judged, reps, { split, said });
  }
  const who = ["it gets", "both get"][count - 1] ?? "all get";
  const because = `${said} Set ${count + 1} goes up once ${who} ${reps.min}.`;
  return turn(judged, reps, { ...split, decision: "add_reps", because });
}

/**
 * Top reps that stay harder than the target, workout after workout, on an assisted lift: set 1 takes less help and
 * the others keep theirs, so the lift moves without every set getting harder. Null before the third such workout.
 */
export function lessHelpFirst(judged: Judged): NextTargetResult | null {
  const reps = judged.assisted ? turnReps(judged) : null;
  const up = nextLoadUp(judged.load, judged.input, true);
  if (reps === null || up === null) {
    return null;
  }
  const held = atThisLoad(judged, HELD_SESSIONS);
  const top = held.every((sets) => repsOf(sets).every((r) => r >= reps.max));
  return held.length === HELD_SESSIONS && top ? firstGoes(judged, reps, up) : null;
}
