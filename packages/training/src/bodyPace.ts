// Body pace: how fast body weight is moving against the way the lifter wants
// it to go, and how much to eat to get back. One weigh-in swings by a pound or
// two of water, so the pace is a line through up to 4 weeks of them, and it is
// only called off when it is off by more than those swings explain.
import type { BodyEntry } from "./bodyTrend.ts";
import { addDays, daysBetween } from "./weeks.ts";

export type BodyDirection = "gain" | "hold" | "lose";

/** The pace to aim for and the paces that are fine, in pounds a week. Losing is below zero. */
export interface BodyTarget {
  readonly aim_lb_week: number;
  readonly low_lb_week: number;
  readonly high_lb_week: number;
}

export interface BodyPace {
  /** Pounds a week, to a tenth. */
  readonly lb_week: number;
  readonly verdict: "on" | "above" | "below";
  /** What to add to a day's eating, or take off it when below zero, to get back to the aim. Zero when on pace. */
  readonly calories_day: number;
}

/** Shares of body weight a week. Faster gain is mostly fat, and faster loss costs muscle. */
const SHARES = {
  gain: { aim: 0.0025, low: 0.001, high: 0.005 },
  hold: { aim: 0, low: -0.002, high: 0.002 },
  lose: { aim: -0.006, low: -0.01, high: -0.003 },
} as const;
/** An advanced lifter builds muscle more slowly, so more of a fast gain is fat. */
const ADVANCED_GAIN_HIGH = 0.0035;
/** How far back the line looks. */
export const PACE_DAYS = 28;
/** Food and water move the first week more than fat or muscle do. */
export const SETTLE_DAYS = 7;
/** Days the weigh-ins must span, and how many there must be, before a pace is read. */
export const MIN_SPAN_DAYS = 14;
export const MIN_WEIGH_INS = 5;
/** A pound a week is about 500 calories a day. */
const CALORIES_PER_LB_WEEK = 500;
/** One change to eating is never bigger than this. */
export const MOST_CALORIES = 500;
/** A lifter already eating less to lose weight is never told to take off more than this. */
export const MOST_OFF_A_CUT = 300;
const LEAST_CALORIES = 100;

export function bodyTarget(direction: BodyDirection, weightLb: number, advanced: boolean): BodyTarget {
  const share = SHARES[direction];
  const high = direction === "gain" && advanced ? ADVANCED_GAIN_HIGH : share.high;
  return { aim_lb_week: share.aim * weightLb, low_lb_week: share.low * weightLb, high_lb_week: high * weightLb };
}

interface Line {
  readonly perWeek: number;
  /** How far the pace could be out from day-to-day swings alone: one standard error. */
  readonly doubt: number;
}

function mean(values: readonly number[]): number {
  return values.reduce((sum, v) => sum + v, 0) / values.length;
}

function line(entries: readonly BodyEntry[], from: string): Line {
  const points = entries.map((e) => ({ x: daysBetween(from, e.local_date) / 7, y: e.value }));
  const x = mean(points.map((p) => p.x));
  const y = mean(points.map((p) => p.y));
  const spread = points.reduce((sum, p) => sum + (p.x - x) ** 2, 0);
  const perWeek = points.reduce((sum, p) => sum + (p.x - x) * (p.y - y), 0) / spread;
  const missed = points.reduce((sum, p) => sum + (p.y - y - perWeek * (p.x - x)) ** 2, 0);
  return { perWeek, doubt: Math.sqrt(missed / (points.length - 2) / spread) };
}

function verdictOf({ perWeek, doubt }: Line, target: BodyTarget): BodyPace["verdict"] {
  if (perWeek - doubt > target.high_lb_week) {
    return "above";
  }
  return perWeek + doubt < target.low_lb_week ? "below" : "on";
}

/** To the nearest 50, from 100 to 500, or 300 less while losing. */
function caloriesBack(target: BodyTarget, perWeek: number): number {
  const offLb = target.aim_lb_week - perWeek;
  const most = target.aim_lb_week < 0 && offLb < 0 ? MOST_OFF_A_CUT : MOST_CALORIES;
  const size = Math.round((Math.abs(offLb) * CALORIES_PER_LB_WEEK) / 50) * 50;
  return Math.sign(offLb) * Math.min(most, Math.max(LEAST_CALORIES, size));
}

/**
 * The pace since the lifter chose a direction on `since`. Null until there are
 * enough weigh-ins after the first week to tell. At most one entry a day, in
 * any order.
 */
export function bodyPace(entries: readonly BodyEntry[], since: string, target: BodyTarget): BodyPace | null {
  const sorted = entries.toSorted((a, b) => a.local_date.localeCompare(b.local_date));
  const last = sorted.at(-1)?.local_date ?? since;
  const settled = addDays(since, SETTLE_DAYS);
  const back = addDays(last, -(PACE_DAYS - 1));
  const from = settled > back ? settled : back;
  const read = sorted.filter((e) => e.local_date >= from);
  const [first] = read;
  if (first === undefined || read.length < MIN_WEIGH_INS || daysBetween(first.local_date, last) < MIN_SPAN_DAYS) {
    return null;
  }
  const found = line(read, first.local_date);
  const verdict = verdictOf(found, target);
  const size = Math.round(Math.abs(found.perWeek) * 10) / 10;
  return {
    lb_week: found.perWeek < 0 && size > 0 ? -size : size,
    verdict,
    calories_day: verdict === "on" ? 0 : caloriesBack(target, found.perWeek),
  };
}
