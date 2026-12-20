// Double progression that reads effort. Top reps earn load, and once the
// lifter's ratings are trusted, two or more RPE points of room earn two
// steps while two or more points too hard take load off. A step over 10% of
// the load waits for two extra reps. Each session's rise is capped.
import { lighterLoad } from "../loads.ts";
import { DEFAULT_GYM } from "../types.ts";
import { displayUnit } from "../units.ts";
import { daysBetween } from "../weeks.ts";
import { assistDown, onTopWithoutHelp } from "./assisted.ts";
import { onTopRepsOnly } from "./repsOnly.ts";
import { atThisLoad, nextLoadUp, ratedRpe, result, rpeForTarget } from "./judged.ts";
import { triedBefore } from "./reach.ts";
import type { Judged } from "./judged.ts";
import type { NextTargetResult } from "./types.ts";
import { clip, loadText } from "./voice.ts";

/** Sessions with a set at RPE 9 or 10 before this lift's ratings move load. */
export const TRUSTED_SESSIONS = 4;
/** Ratings within this many points of target count as on target until trusted. */
const UNTRUSTED_TOLERANCE = 2;
const PER_POINT = 0.04;
const MAX_DROP = 0.2;
const BIG_STEP = 0.1;
/** Sessions at a load that must read too hard before top reps above the RPE range drop it. */
const HEAVY_SESSIONS = 3;
const BIG_STEP_EXTRA_REPS = 2;
/** A dumbbell step over this share of the load points the lifter to their gym's dumbbell steps. */
const HUGE_STEP = 0.25;

/** Whether this lift's ratings are practised enough to move load: 4 sessions with a set at RPE 9+. */
export function trustedRatings(judged: Judged): boolean {
  const near = judged.input.history.filter(
    (e) => e.deload !== true && e.sets.some((s) => s.type !== "warmup" && (s.rpe ?? 0) >= 9),
  );
  return near.length >= TRUSTED_SESSIONS;
}

function median(values: readonly number[]): number {
  const sorted = values.toSorted((a, b) => a - b);
  const mid = Math.floor(sorted.length / 2);
  return sorted.length % 2 === 1 ? (sorted[mid] ?? 0) : ((sorted[mid - 1] ?? 0) + (sorted[mid] ?? 0)) / 2;
}

/**
 * Points of room under the RPE target (negative: over it), the median of the
 * last 2–3 rated sessions at this load, with reps past the top counted as room. Null with fewer than 2: one session
 * is not a trend.
 */
export function effortRoom(judged: Judged): number | null {
  const top = judged.input.prescription.rpe?.max;
  if (top === undefined) {
    return null;
  }
  const rooms = atThisLoad(judged, 3).flatMap((sets) => {
    const rated = sets.map((s) => rpeForTarget(s, judged.input)).filter((r) => r !== null);
    return rated.length === 0 ? [] : [top - Math.max(...rated)];
  });
  return rooms.length >= 2 ? median(rooms) : null;
}

/** The most a load may rise in one session: 5% once calibrated, 10% before. */
function cap(judged: Judged): number {
  return (judged.input.calibration_state ?? "calibrated") === "calibrated" ? 0.05 : 0.1;
}

function adding(judged: Judged, up: number, felt: string): NextTargetResult {
  const change = judged.assisted ? assistDown(up) : `Adding ${loadText(up - judged.load)} ${displayUnit()}.`;
  return result(judged, { load_lb: up, decision: "add_load", because: clip(`Hit ${judged.hit}${felt}. ${change}`) });
}

/** A dumbbell jump of over a quarter: the rack may have smaller steps than You › Units and equipment says. */
function gymHint(judged: Judged, up: number): string {
  const huge = judged.input.exercise.loading_type === "dumbbell" && (up - judged.load) / judged.load > HUGE_STEP;
  return huge ? ", or check your dumbbell steps" : "";
}

/**
 * A step over 10% of the load waits until every set beats the top of the range by two reps, four once a try at
 * that load has missed, so a lifter doesn't cycle between two dumbbells. Linear progression takes it.
 */
function waitForBigStep(judged: Judged, up: number): NextTargetResult | null {
  const { load, assisted, hit } = judged;
  const max = judged.input.prescription.reps?.max ?? 0;
  const fewest = Math.min(...judged.sets.map((s) => s.reps ?? 0));
  if (judged.input.linear === true || assisted || load <= 0 || (up - load) / load <= BIG_STEP) {
    return null;
  }
  const aim = max + BIG_STEP_EXTRA_REPS * (triedBefore(judged, up) ? 2 : 1);
  if (fewest >= aim) {
    return null;
  }
  const because = `Hit ${hit}. Aim for ${aim} before adding ${loadText(up - load)} ${displayUnit()}${gymHint(judged, up)}.`;
  return result(judged, { load_lb: load, decision: "add_reps", because: clip(because) });
}

/** Two steps when trusted ratings show two or more points of room, within the session cap. */
function twoSteps(judged: Judged, up: number): NextTargetResult | null {
  const room = judged.assisted ? null : effortRoom(judged);
  if (room === null || room < 2 || !trustedRatings(judged)) {
    return null;
  }
  const twice = nextLoadUp(up, judged.input, judged.assisted);
  if (twice === null || twice > judged.load * (1 + cap(judged))) {
    return null;
  }
  return adding(judged, twice, ` at RPE ${(judged.input.prescription.rpe?.max ?? 0) - room}`);
}

/** Two steps when the lift's own pace since the last session covers both, within the session cap. */
function paceSteps(judged: Judged, up: number): NextTargetResult | null {
  const { input, load, assisted } = judged;
  const pct = input.pace_pct_per_week ?? null;
  const [latest, before] = input.history;
  if (assisted || pct === null || pct <= 0 || latest === undefined || before === undefined) {
    return null;
  }
  const twice = nextLoadUp(up, input, assisted);
  const gained = ((load * pct) / 100) * (daysBetween(before.local_date, latest.local_date) / 7);
  if (twice === null || twice - load > gained || twice > load * (1 + cap(judged))) {
    return null;
  }
  const because = clip(`Hit ${judged.hit}. Climbing fast, so adding ${loadText(twice - load)} ${displayUnit()}.`);
  return result(judged, { load_lb: twice, decision: "add_load", because });
}

/** Top reps: one step, two with trusted room to spare or a fast pace, reps first when the step is big. */
export function onTop(judged: Judged): NextTargetResult {
  const { input, load, assisted, hit } = judged;
  if (input.exercise.tracking === "reps" && load === 0) {
    return onTopRepsOnly(judged);
  }
  if (assisted && load <= 0) {
    return onTopWithoutHelp(judged);
  }
  const up = nextLoadUp(load, input, assisted);
  if (up === null) {
    const because = clip(`Hit ${hit}. ${loadText(load)} is the heaviest here, so hold.`);
    return result(judged, { load_lb: load, decision: "hold", because });
  }
  return waitForBigStep(judged, up) ?? twoSteps(judged, up) ?? paceSteps(judged, up) ?? adding(judged, up, "");
}

/** Take 4% per point of effort over target off, rounded down; null when that rounds to no change or a big kit step. */
function dropFor(judged: Judged, over: number): number | null {
  const pct = Math.min(PER_POINT * Math.floor(over), MAX_DROP);
  const gym = judged.input.gym ?? DEFAULT_GYM;
  return lighterLoad(judged.load, pct, { loadingType: judged.input.exercise.loading_type, gym });
}

function hardest(judged: Judged): number {
  return Math.max(...judged.sets.map((s) => ratedRpe(s) ?? 0));
}

/** The hardest set's RPE net of reps past the top of the range. */
function hardestForTarget(judged: Judged): number {
  return Math.max(...judged.sets.map((s) => rpeForTarget(s, judged.input) ?? 0));
}

function dropping(judged: Judged, load: number): NextTargetResult {
  const because = clip(`Hit ${judged.hit} at RPE ${hardest(judged)}. Dropping to ${loadText(load)}.`);
  return result(judged, { load_lb: load, decision: "drop", because });
}

/** Two or more points too hard across `sessions` or more recent sessions at this load, trusted: the load that fits. */
function tooHard(judged: Judged, sessions = 2): number | null {
  if (judged.assisted || !trustedRatings(judged) || atThisLoad(judged, 3).length < sessions) {
    return null;
  }
  const room = effortRoom(judged);
  return room === null || room > -2 ? null : dropFor(judged, -room);
}

/**
 * Top reps above the RPE range: moves on reps until ratings are trusted, then holds, and drops once three sessions at
 * this load read too hard. Every rep was made, so two hard days may just be a bad week; dropping on them bounces loads.
 */
export function onHeavy(judged: Judged): NextTargetResult {
  const { input, load, hit } = judged;
  const top = input.prescription.rpe?.max ?? 10;
  if (!trustedRatings(judged) && hardestForTarget(judged) - top <= UNTRUSTED_TOLERANCE) {
    return onTop(judged);
  }
  const lighter = tooHard(judged, HEAVY_SESSIONS);
  if (lighter !== null) {
    return dropping(judged, lighter);
  }
  const because = clip(`Hit ${hit} at RPE ${hardest(judged)}. Same ${loadText(load)} until it's RPE ${top}.`);
  return result(judged, { load_lb: load, decision: "hold", because });
}

/** Inside the range: more reps, unless trusted ratings say the load is two or more points too hard. */
export function onInRange(judged: Judged): NextTargetResult {
  const lighter = tooHard(judged);
  if (lighter !== null) {
    return dropping(judged, lighter);
  }
  const reps = judged.input.prescription.reps;
  const goal = reps === null ? "" : ` Aim for ${reps.max} on every set.`;
  return result(judged, { load_lb: judged.load, decision: "add_reps", because: clip(`Hit ${judged.hit}.${goal}`) });
}
