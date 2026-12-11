// Calendar weeks start on Monday, in the athlete's own time zone. Sessions
// already carry their local_date, so the math never touches time zones.

const DAY_MS = 86_400_000;

function toDayNumber(localDate: string): number {
  const match = /^(\d{4})-(\d{2})-(\d{2})$/.exec(localDate);
  if (match === null) {
    throw new RangeError(`Not a YYYY-MM-DD date: ${localDate}`);
  }
  const [, y, m, d] = match;
  return Date.UTC(Number(y), Number(m) - 1, Number(d)) / DAY_MS;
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
