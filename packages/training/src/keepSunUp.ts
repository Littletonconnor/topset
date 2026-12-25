// Keep the sun up: everyone in it against the nights. A workout lifts the sun
// and each night it sinks. Both are set by the plans of the people in it: about
// 70% of what they plan between them keeps it up to the end, and it goes down
// after two to four nights with nobody training. Nobody carries more than their own plan.
import { addDays, daysBetween } from "./weeks.ts";

/** How high it starts, from 0 at the hills to 1 at the top of the sky. */
export const SUN_START = 0.7;
/** The share of everyone's plan that keeps it up. */
const SHARE_NEEDED = 0.7;
const LIFT_MAX = 0.5;

export interface SunSide {
  /** Workouts planned over the whole challenge. */
  readonly planned: number;
  /** The days they trained in it, oldest first. */
  readonly days: readonly string[];
}

export interface Sun {
  /** 0 at the hills to 1 at the top. */
  readonly height: number;
  /** Where it will be once tonight has passed; the same as now on the last day. */
  readonly by_morning: number;
  /** How much one more workout lifts it. */
  readonly lift: number;
  /** The day it went down; null while it is up. */
  readonly set_on: string | null;
}

const held = (n: number, least: number, most: number) => Math.min(most, Math.max(least, n));
const thousandth = (n: number) => Math.round(n * 1000) / 1000;

/** How far it sinks a night, and how far a workout lifts it. */
export function sunSteps(nights: number, planned: number): { sink: number; lift: number } {
  const sink = SUN_START / held(nights / 2, 2, 4);
  const toMakeUp = sink * nights - SUN_START;
  const lift = held(toMakeUp / (SHARE_NEEDED * Math.max(1, planned)), sink / 2, LIFT_MAX);
  return { sink, lift };
}

/**
 * Where the sun is.
 *
 * @param span the challenge's first and last day.
 * @param today the day it is for whoever is furthest behind, so a night only passes once it has for everyone.
 */
export function sunNow(sides: readonly SunSide[], span: { from: string; to: string }, today: string): Sun {
  const planned = sides.reduce((sum, side) => sum + side.planned, 0);
  const { sink, lift } = sunSteps(daysBetween(span.from, span.to), planned);
  // Workouts past someone's own plan lift nothing.
  const trained = sides.flatMap((side) => side.days.slice(0, side.planned));
  const last = today < span.to ? today : span.to;
  let height = SUN_START;
  for (let day = span.from; day <= last; day = addDays(day, 1)) {
    height = Math.min(1, height + lift * trained.filter((each) => each === day).length);
    if (day < last) {
      height -= sink;
    }
    if (height < 0.0005) {
      return { height: 0, by_morning: 0, lift: thousandth(lift), set_on: day };
    }
  }
  const nightAhead = today >= span.from && today < span.to;
  return {
    height: thousandth(height),
    by_morning: thousandth(Math.max(0, nightAhead ? height - sink : height)),
    lift: thousandth(lift),
    set_on: null,
  };
}
