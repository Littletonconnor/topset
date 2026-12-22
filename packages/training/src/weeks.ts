// Calendar weeks start on Monday, in the athlete's own time zone; a program's
// weeks start on its first day, whatever weekday that is. Sessions already
// carry their local_date, so the math never touches time zones.

const DAY_MS = 86_400_000;

/** Every history walk turns the same few hundred dates into numbers, so answers are kept, as Mondays are below. */
const dayNumbers = new Map<string, number>();
const DAYS_KEPT = 10_000;

function toDayNumber(localDate: string): number {
  const known = dayNumbers.get(localDate);
  if (known !== undefined) {
    return known;
  }
  const match = /^(\d{4})-(\d{2})-(\d{2})$/.exec(localDate);
  if (match === null) {
    throw new RangeError(`Not a YYYY-MM-DD date: ${localDate}`);
  }
  const [, y, m, d] = match;
  const day = Date.UTC(Number(y), Number(m) - 1, Number(d)) / DAY_MS;
  if (dayNumbers.size >= DAYS_KEPT) {
    dayNumbers.clear();
  }
  dayNumbers.set(localDate, day);
  return day;
}

function fromDayNumber(day: number): string {
  return new Date(day * DAY_MS).toISOString().slice(0, 10);
}

/** weekStart runs once per session in every history walk; a lifter's dates repeat, so answers are kept. */
const mondays = new Map<string, string>();
const MONDAYS_KEPT = 10_000;

/** The Monday on or before a local date: weekStart("2026-12-02") → "2026-11-30". */
export function weekStart(localDate: string): string {
  const known = mondays.get(localDate);
  if (known !== undefined) {
    return known;
  }
  const day = toDayNumber(localDate);
  // 1970-01-01 was a Thursday, so day 0 has Monday-based index 3.
  const mondayIndex = (((day + 3) % 7) + 7) % 7;
  const monday = fromDayNumber(day - mondayIndex);
  if (mondays.size >= MONDAYS_KEPT) {
    mondays.clear();
  }
  mondays.set(localDate, monday);
  return monday;
}

/** Whole days from a to b (b − a). */
export function daysBetween(a: string, b: string): number {
  return toDayNumber(b) - toDayNumber(a);
}

export function addDays(localDate: string, days: number): string {
  return fromDayNumber(toDayNumber(localDate) + days);
}

/**
 * The first day of the week a date falls in, for weeks that begin on
 * `firstDay`'s weekday: weekStartFrom("2026-12-16", "2026-12-13") → "2026-12-13".
 */
export function weekStartFrom(localDate: string, firstDay: string): string {
  const offset = daysBetween(firstDay, localDate);
  return addDays(localDate, -(((offset % 7) + 7) % 7));
}
