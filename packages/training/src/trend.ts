// e1RM trend: the least-squares slope of weekly best e1RM, in lb a week.
// Worked in whole numbers (weeks and whole lb) so TypeScript and Swift give
// the same tenth: the slope is an exact fraction, rounded half away from zero.
import { displayUnit, fromPounds } from "./units.ts";
import { daysBetween } from "./weeks.ts";

/** Under this many sessions there is no trend, only dots. */
export const MIN_TREND_EXPOSURES = 3;
/** A slope under 1 lb a week, either way, is flat. */
export const FLAT_TENTHS = 10;

export interface WeekPoint {
  readonly week_of: string;
  readonly e1rm_lb: number;
}

export interface Trend {
  readonly slope_lb_per_week: number;
  readonly label: "up" | "flat" | "down";
  /** Weeks from the first point to the last. */
  readonly weeks: number;
  readonly display: string;
}

/** num / den in tenths, rounded half away from zero. den > 0. */
function tenths(num: number, den: number): number {
  const sign = num < 0 ? -1 : 1;
  return sign * Math.floor((20 * Math.abs(num) + den) / (2 * den));
}

/** 6 → "0.6", −15 → "1.5": the size of a slope in tenths, without its sign. */
function rate(slopeTenths: number): string {
  const abs = Math.abs(slopeTenths);
  const unit = displayUnit();
  const shown = unit === "lb" ? abs : Math.round(fromPounds(abs, unit));
  return `${Math.floor(shown / 10)}.${shown % 10} ${unit} a week`;
}

function describe(label: Trend["label"], slopeTenths: number, weeks: number): string {
  const span = weeks === 1 ? "1 week" : `${weeks} weeks`;
  if (label === "up") {
    return `Up ${rate(slopeTenths)} over ${span}`;
  }
  if (label === "down") {
    return `Down ${rate(slopeTenths)} over ${span}`;
  }
  if (slopeTenths === 0) {
    return `Flat for ${span}`;
  }
  return `Flat for ${span} (${slopeTenths > 0 ? "+" : "\u2212"}${rate(slopeTenths)})`;
}

/**
 * Trend of weekly best e1RM. null with fewer than 3 exposures (sessions), or
 * when every point is in the same week, so no slope exists.
 */
export function e1rmTrend(points: readonly WeekPoint[], exposures: number): Trend | null {
  const first = points[0];
  if (first === undefined || exposures < MIN_TREND_EXPOSURES) {
    return null;
  }
  let n = 0;
  let sx = 0;
  let sy = 0;
  let sxx = 0;
  let sxy = 0;
  let lastX = 0;
  for (const p of points) {
    const x = daysBetween(first.week_of, p.week_of) / 7;
    n += 1;
    sx += x;
    sy += p.e1rm_lb;
    sxx += x * x;
    sxy += x * p.e1rm_lb;
    lastX = Math.max(lastX, x);
  }
  const den = n * sxx - sx * sx;
  if (den === 0) {
    return null;
  }
  const slopeTenths = tenths(n * sxy - sx * sy, den);
  const rising = slopeTenths > 0 ? "up" : "down";
  const label = Math.abs(slopeTenths) < FLAT_TENTHS ? "flat" : rising;
  return { slope_lb_per_week: slopeTenths / 10, label, weeks: lastX, display: describe(label, slopeTenths, lastX) };
}
