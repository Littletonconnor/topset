// When a challenge runs and when each of its results is due. On dates the
// lifter picked it runs just those days. Otherwise it runs to Sunday, or a duel 4 or 8 weeks. A result is
// in once the last day has ended for every member, and final 12 hours later.
import type { ChallengeKind, ChallengeSpec } from "@topset/schema/challenges.ts";
import type { ResultKind } from "@topset/training/challengeScore.ts";
import { addDays, weekStart } from "@topset/training/weeks.ts";
import { localDate } from "./periods.ts";

/** An invite waits this long for an answer. */
export const INVITE_DAYS = 3;
/** A result can still change for this long after the last member's last day ends, so late syncs count. */
const SETTLE_MS = 12 * 3_600_000;

export interface Period {
  readonly kind: ResultKind;
  readonly from: string;
  readonly to: string;
}

/** The first day: this week's Monday, today, or the next Monday. */
export function firstDay(starts: Exclude<ChallengeSpec["starts"], "dates">, today: string): string {
  if (starts === "this_week") {
    return weekStart(today);
  }
  if (starts === "now") {
    return today;
  }
  return addDays(weekStart(today), 7);
}

/** The last day for a challenge starting on `from`. */
export function lastDay(kind: ChallengeKind, from: string, weeks: number | null): string {
  const days = kind === "duel" ? (weeks ?? 4) * 7 : 7;
  return addDays(kind === "duel" ? from : weekStart(from), days - 1);
}

/** The days a new challenge runs: the ones the lifter picked, or worked out from today. */
export function spanOf(spec: ChallengeSpec, today: string): { from: string; to: string } {
  if (spec.starts === "dates") {
    return { from: spec.starts_on ?? today, to: spec.ends_on ?? today };
  }
  const from = firstDay(spec.starts, today);
  return { from, to: lastDay(spec.kind, from, spec.weeks) };
}

/** The one period a challenge gets a result for: all of it. */
export const periodOf = (challenge: { kind: ChallengeKind; startsOn: string; endsOn: string }): Period => ({
  kind: challenge.kind,
  from: challenge.startsOn,
  to: challenge.endsOn,
});

/** Whether a day ended at least 12 hours ago in every one of the time zones. */
export function settledBy(day: string, timeZones: readonly string[], now: Date): boolean {
  const settled = new Date(now.getTime() - SETTLE_MS);
  return timeZones.every((tz) => localDate(settled, tz) > day);
}

/** Whether the period's last day has ended for every member, so it has a result. */
export const isDue = (period: Period, timeZones: readonly string[], now: Date): boolean =>
  timeZones.every((tz) => localDate(now, tz) > period.to);

/** The weeks a span touches, each cut to the span: what one frozen plan covers. */
export function weeksIn(span: { from: string; to: string }): { weekOf: string; from: string; to: string }[] {
  const weeks: { weekOf: string; from: string; to: string }[] = [];
  for (let monday = weekStart(span.from); monday <= span.to; monday = addDays(monday, 7)) {
    const sunday = addDays(monday, 6);
    weeks.push({
      weekOf: monday,
      from: monday < span.from ? span.from : monday,
      to: sunday > span.to ? span.to : sunday,
    });
  }
  return weeks;
}

/**
 * The weeks a challenge's plans are frozen by. On picked dates they run seven
 * days from its first day, so a week from Friday asks for one whole week of
 * plan rather than two rounded parts of one.
 */
export function planWeeks(challenge: { starts: ChallengeSpec["starts"]; startsOn: string; endsOn: string }) {
  const { startsOn, endsOn } = challenge;
  if (challenge.starts !== "dates") {
    return weeksIn({ from: startsOn, to: endsOn });
  }
  const weeks: ReturnType<typeof weeksIn> = [];
  for (let from = startsOn; from <= endsOn; from = addDays(from, 7)) {
    const last = addDays(from, 6);
    weeks.push({ weekOf: from, from, to: last > endsOn ? endsOn : last });
  }
  return weeks;
}
