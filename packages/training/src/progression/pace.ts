// A lift's pace: how fast its best set's e1RM climbs, in percent a week. It is
// the median of the slopes between every pair of recent sessions, which one
// noisy session cannot move, blended with a prior by experience and lift kind
// until the log holds enough sessions to speak for itself. Sessions before
// the last break of more than 2 weeks don't count: a lift coming back is
// measured on its own climb. Worked in the same order in Swift, so both give
// the same hundredth.
import type { Experience } from "../calibration/priors.ts";
import { daysBetween } from "../weeks.ts";
import { bestE1rm } from "./stall.ts";
import type { NextTargetInput } from "./types.ts";

/** Pace reads at most this many recent sessions. */
export const PACE_SESSIONS = 10;
/** Under this many sessions since the last break, pace is the prior alone. */
export const PACE_MIN_SESSIONS = 3;
/** The prior counts as this many sessions when blended with the log. */
export const PACE_PRIOR_SESSIONS = 4;
/** A gap longer than this many days starts a new run. */
export const PACE_BREAK_DAYS = 14;

/** Percent a week a compound lift is expected to climb, by experience. Isolation lifts climb half as fast. */
export const PACE_PRIOR_PCT: Readonly<Record<Experience, number>> = {
  new: 1.5,
  intermediate: 0.5,
  advanced: 0.25,
};

export interface PacePoint {
  readonly local_date: string;
  /** The best e1RM of that session's working sets. */
  readonly e1rm_lb: number;
}

export interface PaceInput {
  /** One point per session, most recent first. */
  readonly points: readonly PacePoint[];
  readonly experience: Experience;
  readonly mechanic: "compound" | "isolation";
}

export interface Pace {
  /** Percent of e1RM a week, to the hundredth. Negative when the lift is sliding. */
  readonly pct_per_week: number;
  /** The same in pounds at the latest e1RM, to the tenth; null with no sessions. */
  readonly lb_per_week: number | null;
  /** Sessions since the last break that the pace read. */
  readonly sessions: number;
  /** "prior" while the log is too short to count, else "log". */
  readonly source: "prior" | "log";
}

/** x to `places` decimals, half away from zero, as Swift's `rounded()` does. */
function round(x: number, places: number): number {
  const f = 10 ** places;
  return (Math.sign(x) * Math.round(Math.abs(x) * f)) / f;
}

function median(values: readonly number[]): number {
  const sorted = values.toSorted((a, b) => a - b);
  const mid = Math.floor(sorted.length / 2);
  const hi = sorted[mid] ?? 0;
  return sorted.length % 2 === 1 ? hi : ((sorted[mid - 1] ?? 0) + hi) / 2;
}

/** Points since the last break, newest first, at most PACE_SESSIONS. */
export function paceRun(points: readonly PacePoint[]): readonly PacePoint[] {
  const run: PacePoint[] = [];
  for (const point of points) {
    const newer = run.at(-1);
    if (newer !== undefined && daysBetween(point.local_date, newer.local_date) > PACE_BREAK_DAYS) {
      break;
    }
    run.push(point);
    if (run.length === PACE_SESSIONS) {
      break;
    }
  }
  return run;
}

/** The prior pace for a lift, percent a week. */
export function priorPace(experience: Experience, mechanic: PaceInput["mechanic"]): number {
  const pct = PACE_PRIOR_PCT[experience];
  return mechanic === "isolation" ? pct / 2 : pct;
}

/** Pounds a week between every pair of sessions in a run, newest first. */
function slopes(run: readonly PacePoint[]): number[] {
  const oldest = run.at(-1)?.local_date ?? "";
  const day = run.map((p) => daysBetween(oldest, p.local_date));
  const e1rm = run.map((p) => p.e1rm_lb);
  const out: number[] = [];
  for (let i = 0; i < run.length; i += 1) {
    for (let j = i + 1; j < run.length; j += 1) {
      const days = (day[i] ?? 0) - (day[j] ?? 0);
      if (days > 0) {
        out.push((((e1rm[i] ?? 0) - (e1rm[j] ?? 0)) * 7) / days);
      }
    }
  }
  return out;
}

/** The lift's own pace before the prior is blended in, percent a week to the hundredth; null under 3 sessions. */
export function ownPace(points: readonly PacePoint[]): number | null {
  const run = paceRun(points);
  const between = run.length < PACE_MIN_SESSIONS ? [] : slopes(run);
  return between.length === 0 ? null : round((median(between) / median(run.map((p) => p.e1rm_lb))) * 100, 2);
}

/** The pace of one lift from its recent sessions. */
export function pace(input: PaceInput): Pace {
  const run = paceRun(input.points);
  const prior = priorPace(input.experience, input.mechanic);
  const latest = run[0]?.e1rm_lb ?? null;
  const inLb = (pct: number): number | null => (latest === null ? null : round((pct / 100) * latest, 1));
  const between = run.length < PACE_MIN_SESSIONS ? [] : slopes(run);
  if (between.length === 0) {
    return { pct_per_week: prior, lb_per_week: inLb(prior), sessions: run.length, source: "prior" };
  }
  const own = (median(between) / median(run.map((p) => p.e1rm_lb))) * 100;
  const weight = run.length / (run.length + PACE_PRIOR_SESSIONS);
  const pct = round(weight * own + (1 - weight) * prior, 2);
  return { pct_per_week: pct, lb_per_week: inLb(pct), sessions: run.length, source: "log" };
}

/** A slot's pace from its own history for `pace_pct_per_week`: null while it rests on the prior. Deload weeks are left out. */
export function historyPace(
  input: Pick<NextTargetInput, "history" | "prescription" | "exercise">,
  experience: Experience,
  mechanic: PaceInput["mechanic"],
): number | null {
  const points = input.history.flatMap((exposure) => {
    const best = exposure.deload === true ? null : bestE1rm(input, exposure);
    return best === null ? [] : [{ local_date: exposure.local_date, e1rm_lb: best }];
  });
  const found = pace({ points, experience, mechanic });
  return found.source === "log" ? found.pct_per_week : null;
}
