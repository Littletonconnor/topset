// Challenge scoring. Plan points for showing up as
// planned, a lift duel's gain paced by level, who won, a season's points, the
// trophies a result earns and the record between two lifters. The server runs
// it; the phone shows the result. New bests score nothing: an honest RPE and a
// deload taken on schedule never cost points.
import { epleyRir } from "./e1rm.ts";
import type { Exposure } from "./exposures.ts";
import type { Level } from "./liftLevel.ts";
import { isRpe, rirFromRpe } from "./rpe.ts";

/** Points for training every planned day of a week. */
export const PLAN_POINTS = 300;
/** Weeks of a 12-week season that count toward the champion. */
export const SEASON_WEEKS_COUNTED = 10;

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
  /** The best estimated max in the 12 weeks before the duel. */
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

/** One side of a lift duel, from that lifter's exposures of the lift during the duel. */
export function duelScore(side: DuelSide, during: readonly Exposure[], weeks: number): DuelScore {
  const top = qualifyingBest(during, DUEL_MIN_RPE);
  const gainPct = top === null || side.startLb <= 0 ? 0 : Math.max(0, tenth((top / side.startLb - 1) * 100));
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

/** A season's points: the sum of a member's best 10 weeks. */
export function seasonPoints(weekly: readonly number[]): number {
  return weekly
    .toSorted((a, b) => b - a)
    .slice(0, SEASON_WEEKS_COUNTED)
    .reduce((sum, points) => sum + points, 0);
}

/** A goal is met when the group trained every planned day it counted. */
export const goalReached = (trained: number, planned: number): boolean => planned > 0 && trained >= planned;

type LiftResult = "week" | "duel" | "league_week" | "season" | "goal" | "both";
export type ResultKind = LiftResult | "miles" | "miles_goal" | "miles_week" | "miles_race" | "minutes";
type LiftTrophy =
  | "week_won"
  | "duel_won"
  | "league_week"
  | "season_champion"
  | "goal_reached"
  | "rematch_won"
  | "plan_kept"
  | "week_together";
export type TrophyKind = LiftTrophy | "miles_won" | "miles_goal_reached" | "miles_race_won" | "cardio_won";

export interface MemberResult {
  readonly kind: ResultKind;
  /** For a goal, won means reached and lost means missed. */
  readonly outcome: Outcome;
  /** A rematch against the person who won the first one. */
  readonly rematch: boolean;
  /** Days trained and planned in a week or a league week; null where the result kept none. */
  readonly trained?: number | null;
  readonly planned?: number | null;
}

/** What each result kind earns; a miles race's weeks earn nothing, only the race does. */
const TROPHY: Readonly<Record<ResultKind, TrophyKind | null>> = {
  week: "week_won",
  duel: "duel_won",
  league_week: "league_week",
  season: "season_champion",
  goal: "goal_reached",
  both: "week_together",
  miles: "miles_won",
  miles_goal: "miles_goal_reached",
  miles_week: null,
  miles_race: "miles_race_won",
  minutes: "cardio_won",
};

/** Every planned day of a week or a league week trained, win or lose; days past the plan add nothing. */
export function planKept(result: MemberResult): boolean {
  const { trained, planned } = result;
  const weekly = result.kind === "week" || result.kind === "league_week" || result.kind === "both";
  return weekly && typeof trained === "number" && typeof planned === "number" && planned > 0 && trained >= planned;
}

/**
 * The trophies one member's result earns, Plan kept first. A tie earns no win,
 * except equal points at a league's top.
 */
export function trophiesOf(result: MemberResult): TrophyKind[] {
  const kept: TrophyKind[] = planKept(result) ? ["plan_kept"] : [];
  const earned = result.outcome === "won" || (result.kind === "league_week" && result.outcome === "tied");
  const trophy = TROPHY[result.kind];
  if (!earned || trophy === null) {
    return kept;
  }
  return result.rematch && result.kind !== "both" ? [...kept, trophy, "rematch_won"] : [...kept, trophy];
}

/** The kinds one of two lifters wins. */
const PAIR_RACES: ReadonlySet<ResultKind> = new Set(["week", "duel", "miles", "minutes"]);

export interface HeadToHead {
  readonly won: number;
  readonly lost: number;
  readonly tied: number;
}

/** The record between two lifters, from the caller's outcomes in weeks, duels, miles duels and cardio minutes between just the two. */
export function headToHead(results: readonly Pick<MemberResult, "kind" | "outcome">[]): HeadToHead {
  const counted = results.filter((r) => PAIR_RACES.has(r.kind));
  return {
    won: counted.filter((r) => r.outcome === "won").length,
    lost: counted.filter((r) => r.outcome === "lost").length,
    tied: counted.filter((r) => r.outcome === "tied").length,
  };
}
