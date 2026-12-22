// How far a lifter's effort ratings run from the truth, in reps, learned from
// what they lifted next. One number per lifter, read wherever effort is judged:
// progression, the set-to-set rule, today's reading and calibration. Logged
// ratings are never changed; the offset only changes how they are read.
import { rirBias } from "./calibration/observe.ts";
import type { Experience } from "./calibration/priors.ts";
import { addDays } from "./weeks.ts";

/** Ratings in this window, ending on `as_of`, teach the offset. */
export const OFFSET_DAYS = 56;
/** A later set this many days on or fewer still says what the rating meant. */
const LATER_DAYS = 28;
/** Ratings this hard or harder are checked: two reps left or fewer, where people judge best. */
const CHECKED_RPE = 8;
/** Sets of more reps than this are too far from failure for a rating to say much. */
const MAX_REPS = 12;
/** The offset never runs past this many reps either way. */
export const MAX_OFFSET = 2;
/** The prior's spread is at least this, in reps, so a lifter's own sets move it within a few sessions. */
const MIN_PRIOR_SPREAD = 1;
/** One session's evidence, in reps: about a rep of noise. */
const SESSION_NOISE = 1;
/** Past this many reps one session's evidence is clamped: a big beat is mostly new strength. */
const MAX_EVIDENCE = 3;
/** The offset is used once it is at least this many reps... */
const APPLY_FROM = 1;
/** ...and its spread is under this. */
const APPLY_SPREAD = 0.5;

export interface OffsetSet {
  readonly load_lb: number;
  readonly reps: number | null;
  readonly rpe: number | null;
  /** Warm-ups are never rated and never count. Absent means a work set. */
  readonly type?: string;
}

export interface OffsetExposure {
  readonly local_date: string;
  readonly sets: readonly OffsetSet[];
}

export interface OffsetInput {
  /** Each lift's sessions, in any order: one entry per lift. */
  readonly lifts: readonly (readonly OffsetExposure[])[];
  readonly experience: Experience;
  readonly as_of: string;
}

export interface RatingOffset {
  /** Reps the lifter's ratings run easy: positive when sets had more left than rated, negative when fewer. */
  readonly reps: number;
  /** How sure Topset is, in reps. */
  readonly spread: number;
  /** Sessions that taught it. */
  readonly sessions: number;
}

interface Rated {
  readonly date: string;
  readonly load_lb: number;
  readonly reps: number;
  readonly rpe: number;
}

/** Rounds half away from zero, to two places, as Swift's `rounded()` does. */
function round2(value: number): number {
  return (Math.sign(value) * Math.round(Math.abs(value) * 100)) / 100;
}

function rated(exposure: OffsetExposure): Rated[] {
  return exposure.sets.flatMap((set) =>
    set.type === "warmup" || set.rpe === null || set.reps === null || set.reps < 1 || set.load_lb <= 0
      ? []
      : [{ date: exposure.local_date, load_lb: set.load_lb, reps: set.reps, rpe: set.rpe }],
  );
}

/** A later set, within 28 days, at the same or a heavier load. */
function speaks(set: Rated, next: Rated, until: string): boolean {
  return next.date > set.date && next.date <= until && next.load_lb >= set.load_lb;
}

/**
 * What later sets say about one checked set, in reps past what its rating
 * said was possible: a later set at the same or a heavier load that beat it
 * says at least that many (the rating ran hard), and a later set to failure
 * (RPE 10) at the same load says exactly how many. Null when no later set
 * speaks to it.
 */
function evidence(set: Rated, later: readonly Rated[]): number | null {
  const possible = set.reps + (10 - set.rpe);
  const until = addDays(set.date, LATER_DAYS);
  let beat: number | null = null;
  let failure: number | null = null;
  for (const next of later) {
    if (!speaks(set, next, until)) {
      continue;
    }
    const by = next.reps - possible;
    if (by > 0) {
      beat = Math.max(beat ?? 0, by);
    } else if (next.rpe === 10 && next.load_lb === set.load_lb) {
      failure = failure === null ? by : Math.max(failure, by);
    }
  }
  return beat ?? failure;
}

/** One reading per lift and session that has evidence: the mean of its checked sets', clamped. */
function readings(lift: readonly OffsetExposure[], from: string, asOf: string): { date: string; z: number }[] {
  // The window first: a year of sessions holds far more than the 8 weeks read.
  const sets = lift.filter((exposure) => exposure.local_date >= from && exposure.local_date <= asOf).flatMap(rated);
  const byDate = new Map<string, number[]>();
  for (const set of sets) {
    if (set.rpe < CHECKED_RPE || set.rpe >= 10 || set.reps > MAX_REPS) {
      continue;
    }
    const z = evidence(set, sets);
    if (z !== null) {
      byDate.set(set.date, [...(byDate.get(set.date) ?? []), z]);
    }
  }
  return [...byDate].map(([date, zs]) => {
    const mean = zs.reduce((a, b) => a + b, 0) / zs.length;
    return { date, z: Math.max(-MAX_EVIDENCE, Math.min(MAX_EVIDENCE, mean)) };
  });
}

/** Distinct days with a set at RPE 9 or 10: practice at rating effort, which shrinks the prior. */
function nearFailureDays(lifts: OffsetInput["lifts"], from: string, asOf: string): number {
  const days = new Set<string>();
  for (const exposure of lifts.flat()) {
    if (exposure.local_date >= from && exposure.local_date <= asOf && rated(exposure).some((s) => s.rpe >= 9)) {
      days.add(exposure.local_date);
    }
  }
  return days.size;
}

/**
 * The lifter's rating offset. It starts at calibration's lean (a rep for a
 * new lifter, half for an intermediate, none for an advanced one, shrinking
 * with practice near failure), at least a rep unsure, and moves with each session's evidence by the
 * weighted update calibration uses, oldest first, bounded to ±2 reps.
 */
export function ratingOffset(input: OffsetInput): RatingOffset {
  const from = addDays(input.as_of, -(OFFSET_DAYS - 1));
  const prior = rirBias({
    experience: input.experience,
    sex: null,
    bodyweight_lb: null,
    near_failure_sessions: nearFailureDays(input.lifts, from, input.as_of),
  });
  const seen = input.lifts
    .flatMap((lift) => readings(lift, from, input.as_of))
    .toSorted((a, b) => a.date.localeCompare(b.date) || a.z - b.z);
  let mu = prior.reps;
  let variance = Math.max(prior.sd, MIN_PRIOR_SPREAD) ** 2;
  for (const { z } of seen) {
    const gain = variance / (variance + SESSION_NOISE ** 2);
    mu = Math.max(-MAX_OFFSET, Math.min(MAX_OFFSET, mu + gain * (z - mu)));
    variance *= 1 - gain;
  }
  return { reps: round2(mu), spread: round2(Math.sqrt(variance)), sessions: seen.length };
}

/** The whole reps to correct ratings by: the offset once it is a rep or more and sure, else 0. */
export function appliedOffset(offset: RatingOffset | null | undefined): number {
  if (offset === null || offset === undefined || Math.abs(offset.reps) < APPLY_FROM || offset.spread >= APPLY_SPREAD) {
    return 0;
  }
  return Math.sign(offset.reps) * Math.round(Math.abs(offset.reps));
}

/**
 * The effort a rating stands for once the offset is applied: an 8 from a
 * lifter whose ratings run a rep easy reads as 7. RPE 6 and below mean 4 or
 * more reps left and RPE 10 means none, so neither moves; the rest move by
 * the offset and stop at 6 and 10.
 */
export function correctedRpe(rpe: number, applied: number): number {
  if (applied === 0 || rpe <= 6 || rpe >= 10) {
    return rpe;
  }
  return Math.max(6, Math.min(10, rpe - applied));
}
