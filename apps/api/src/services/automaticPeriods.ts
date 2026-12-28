// The weeks and months of the challenges that start themselves. A week belongs
// to the month its Monday is in, so a month of weeks ends on a Sunday.
import type { AutomaticKind } from "@topset/schema/automaticChallenges.ts";
import { addDays, weekStart } from "@topset/training/weeks.ts";

export interface Span {
  readonly from: string;
  readonly to: string;
}

const MONTHLY: ReadonlySet<AutomaticKind> = new Set(["fastest_mile", "new_bests"]);
export const isMonthly = (kind: AutomaticKind): boolean => MONTHLY.has(kind);

const firstOf = (day: string): string => `${day.slice(0, 7)}-01`;
/** The 1st of the month after a day's. */
const nextMonth = (day: string): string => firstOf(addDays(firstOf(day), 31));

/** The week or month a day falls in. */
export function periodOn(kind: AutomaticKind, day: string): Span {
  return isMonthly(kind)
    ? { from: firstOf(day), to: addDays(nextMonth(day), -1) }
    : { from: weekStart(day), to: addDays(weekStart(day), 6) };
}

/** The one before it. */
export const periodBefore = (kind: AutomaticKind, period: Span): Span => periodOn(kind, addDays(period.from, -1));

/** The periods that decide a month's trophy: its weeks, or the month itself. */
export function periodsIn(kind: AutomaticKind, month: string): Span[] {
  if (isMonthly(kind)) {
    return [periodOn(kind, month)];
  }
  const weeks: Span[] = [];
  for (let from = weekStart(addDays(month, 6)); from < nextMonth(month); from = addDays(from, 7)) {
    weeks.push({ from, to: addDays(from, 6) });
  }
  return weeks;
}

/** The 1st of the month a period counts toward. */
export const monthOf = (period: Span): string => firstOf(period.from);

/** The months from a day's to another's, oldest first. */
export function monthsBetween(first: string, last: string): string[] {
  const months: string[] = [];
  for (let month = firstOf(first); month <= last; month = nextMonth(month)) {
    months.push(month);
  }
  return months;
}

/**
 * The first day that counts for someone turning it on. A month counts from its
 * 1st, since only their best in it matters; a week starts on the next Monday,
 * or today when it is one, so everyone has the same seven days.
 */
export function startsOn(kind: AutomaticKind, today: string): string {
  const { from, to } = periodOn(kind, today);
  return isMonthly(kind) || from === today ? from : addDays(to, 1);
}
