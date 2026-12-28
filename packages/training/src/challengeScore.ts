// Challenge scoring. Plan points for showing up as
// planned, a lift duel's gain paced by level, and who won. The server runs
// it; the phone shows the result. New bests score nothing: an honest RPE and a
// deload taken on schedule never cost points.
import { epleyRir } from "./e1rm.ts";
import type { Exposure } from "./exposures.ts";
import type { Level } from "./liftLevel.ts";
import { isRpe, rirFromRpe } from "./rpe.ts";

/** Points for training every planned day of a week. */
export const PLAN_POINTS = 300;

const BEST_MAX_REPS = 10;
const DUEL_MIN_RPE = 8;
const WEEKS_A_MONTH = 4.35;
/** Months of logging a lift after which a lifter with no level paces as Intermediate. */
const SETTLED_MONTHS = 6;

/** The usual monthly gain in estimated max, in percent, by level at the start. */
export const USUAL_MONTHLY_GAIN: Readonly<Record<Level, number>> = {
  beginner: 2.5,
  novice: 1.25,
  intermediate: 1,
  advanced: 0.6,
  elite: 0.25,
};

const tenth = (n: number) => Math.round(n * 10) / 10;

/** 300 for every planned day trained, in proportion; days past the plan add nothing. */
export function planPoints(trained: number, planned: number): number {
  return planned <= 0 ? 0 : Math.round((PLAN_POINTS * Math.min(Math.max(0, trained), planned)) / planned);
}

/** The best estimated max from sets of at most 10 reps at `minRpe` or harder. */
export function qualifyingBest(exposures: readonly Exposure[], minRpe: number): number | null {
  let top: number | null = null;
  for (const exposure of exposures) {
    for (const set of exposure.sets) {
      if (set.rpe !== null && isRpe(set.rpe) && set.rpe >= minRpe && set.reps <= BEST_MAX_REPS) {
        const e1rm = epleyRir(set.load_lb, set.reps, rirFromRpe(set.rpe));
        top = top === null || e1rm > top ? e1rm : top;
      }
    }
  }
  return top;
}

export interface Span {
  /** First and last local dates, inclusive. */
  readonly from: string;
  readonly to: string;
}

/** The usual monthly gain for a lifter, from their level or, without one, how long they have logged the lift. */
export function usualMonthlyGain(level: Level | null, monthsLogged: number): number {
  if (level !== null) {
    return USUAL_MONTHLY_GAIN[level];
  }
  return monthsLogged < SETTLED_MONTHS ? USUAL_MONTHLY_GAIN.novice : USUAL_MONTHLY_GAIN.intermediate;
}

/** The usual gain over some weeks at a lifter's level, in percent: what a pace of 1× means. */
export function usualGainPct(level: Level | null, monthsLogged: number, weeks: number): number {
  return usualMonthlyGain(level, monthsLogged) * (Math.max(1, weeks) / WEEKS_A_MONTH);
}

export interface DuelSide {
  /** The best estimated max in the 12 weeks before the duel; 0 with none, when the first hard day in it is the start. */
  readonly startLb: number;
  readonly level: Level | null;
  readonly monthsLogged: number;
}

export interface DuelScore {
  /** Percent above the start, to a tenth; never below 0. */
  readonly gainPct: number;
  /** Gain over the usual gain for the weeks run so far, to a tenth. */
  readonly pace: number;
}

/** The best of the first day with a hard set: where a lifter new to the lift starts. */
function firstBest(during: readonly Exposure[]): number {
  const hard = during.filter((e) => qualifyingBest([e], DUEL_MIN_RPE) !== null);
  const first = hard.map((e) => e.local_date).toSorted()[0];
  const day = hard.filter((e) => e.local_date === first);
  return qualifyingBest(day, DUEL_MIN_RPE) ?? 0;
}

/** One side of a lift duel, from that lifter's exposures of the lift during the duel. */
export function duelScore(side: DuelSide, during: readonly Exposure[], weeks: number): DuelScore {
  const start = side.startLb > 0 ? side.startLb : firstBest(during);
  const top = qualifyingBest(during, DUEL_MIN_RPE);
  const gainPct = top === null || start <= 0 ? 0 : Math.max(0, tenth((top / start - 1) * 100));
  const usual = usualGainPct(side.level, side.monthsLogged, weeks);
  return { gainPct, pace: tenth(gainPct / usual) };
}

export type Outcome = "won" | "lost" | "tied";

/** The highest score wins; when several share it, they tie, and everyone else loses. */
export function outcomes(scores: readonly number[]): Outcome[] {
  const top = Math.max(...scores);
  const atTop = scores.filter((score) => score === top).length;
  const atTopOutcome: Outcome = atTop > 1 ? "tied" : "won";
  return scores.map((score) => (score === top ? atTopOutcome : "lost"));
}

/** Among several friends, everyone level at the top wins together; with nothing done by anyone, nobody does. */
export function groupOutcomes(scores: readonly number[]): Outcome[] {
  const top = Math.max(...scores);
  const atTopOutcome: Outcome = top > 0 ? "won" : "tied";
  return scores.map((score) => (score === top ? atTopOutcome : "lost"));
}

/** Kinds with rules of their own, each in its own file. */
export type GameKind =
  | "ball"
  | "bingo"
  | "sun"
  | "relay"
  | "match"
  | "push_ups"
  | "most_reps"
  | "deck"
  | "hang"
  | "fastest_mile"
  | "first_miles";
export type ResultKind = "week" | "duel" | GameKind | "miles" | "minutes";
export interface MemberResult {
  readonly kind: ResultKind;
  readonly outcome: Outcome;
  /** A rematch against the person who won the first one. */
  readonly rematch: boolean;
  /** Days trained and planned in a week; null where the result kept none. */
  readonly trained?: number | null;
  readonly planned?: number | null;
}
