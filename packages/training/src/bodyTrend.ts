// Body trend: a body weight or measurement over time, as the 7-day average,
// its change over 4 weeks, and calendar-week averages. Averages are rounded to
// a tenth, and the change is the difference of the rounded averages, so the
// numbers a lifter reads always add up.
import { addDays, weekStart } from "./weeks.ts";

/** One day's value, in the unit the type's name ends with (lb, in, pct). */
export interface BodyEntry {
  readonly local_date: string;
  readonly value: number;
}

export interface BodyWeek {
  /** Monday. */
  readonly week_of: string;
  readonly average: number;
  readonly entries: number;
}

export interface BodyTrend {
  readonly latest: BodyEntry;
  /** The average of entries in the 7 days ending on the latest entry. */
  readonly average_7d: number;
  /** average_7d against the 7 days ending 28 days before the latest entry; null with no entry there. */
  readonly change_4w: number | null;
  /** Newest first, only weeks with an entry. */
  readonly weeks: readonly BodyWeek[];
}

/** The days the average spans, the latest one included. */
export const AVERAGE_DAYS = 7;
/** How far back the change looks. */
export const CHANGE_DAYS = 28;

/** Tenths, half away from zero: values here are positive, so half up. */
function tenths(value: number): number {
  return Math.round(value * 10);
}

function averageTenths(values: readonly number[]): number {
  return tenths(values.reduce((sum, value) => sum + value, 0) / values.length);
}

/** Entries in the 7 days ending on `last`. */
function windowEnding(entries: readonly BodyEntry[], last: string): number[] {
  const first = addDays(last, -(AVERAGE_DAYS - 1));
  return entries.filter((entry) => entry.local_date >= first && entry.local_date <= last).map((entry) => entry.value);
}

function weeksOf(entries: readonly BodyEntry[]): BodyWeek[] {
  const byWeek = new Map<string, number[]>();
  for (const entry of entries) {
    const week = weekStart(entry.local_date);
    byWeek.set(week, [...(byWeek.get(week) ?? []), entry.value]);
  }
  return [...byWeek.entries()]
    .toSorted(([a], [b]) => b.localeCompare(a))
    .map(([week_of, values]) => ({ week_of, average: averageTenths(values) / 10, entries: values.length }));
}

/**
 * The trend of one body measure, from at most one entry a day. Null with no
 * entries. Entries may come in any order.
 */
export function bodyTrend(entries: readonly BodyEntry[]): BodyTrend | null {
  const sorted = entries.toSorted((a, b) => a.local_date.localeCompare(b.local_date));
  const latest = sorted.at(-1);
  if (latest === undefined) {
    return null;
  }
  const now = averageTenths(windowEnding(sorted, latest.local_date));
  const before = windowEnding(sorted, addDays(latest.local_date, -CHANGE_DAYS));
  return {
    latest,
    average_7d: now / 10,
    change_4w: before.length === 0 ? null : (now - averageTenths(before)) / 10,
    weeks: weeksOf(sorted),
  };
}
