// When a challenge runs and when each of its results is due. On dates the
// lifter picked it runs just those days. Otherwise a week, miles duel or cardio minutes runs to Sunday, a duel 4 or 8 weeks, a
// league 12 weeks scored each week and then as a season, a miles race 4 weeks
// scored each week and then as a whole, a goal or miles goal to the month's end. A result is
// final 12 hours after the period's last day ends for every member.
import type { ChallengeKind, ChallengeSpec } from "@topset/schema/challenges.ts";
import type { ResultKind } from "@topset/training/challengeScore.ts";
import { addDays, weekStart } from "@topset/training/weeks.ts";
import { localDate } from "./periods.ts";

export const LEAGUE_WEEKS = 12;
export const MILES_RACE_WEEKS = 4;
/** An invite waits this long for an answer. */
export const INVITE_DAYS = 3;
/** Results wait this long after the last member's last day ends, so late syncs still count. */
const SETTLE_MS = 12 * 3_600_000;

export interface Period {
  readonly kind: ResultKind;
  readonly from: string;
  readonly to: string;
}

const monthEnd = (date: string) => addDays(`${addDays(`${date.slice(0, 7)}-28`, 4).slice(0, 7)}-01`, -1);

/** The first day: this week's Monday, today, or the next Monday (the 1st of next month for a goal). */
export function firstDay(
  kind: ChallengeKind,
  starts: Exclude<ChallengeSpec["starts"], "dates">,
  today: string,
): string {
  if (starts === "this_week") {
    return weekStart(today);
  }
  if (starts === "now") {
    return today;
  }
  return kind === "goal" || kind === "miles_goal" ? addDays(monthEnd(today), 1) : addDays(weekStart(today), 7);
}

/** The last day for a challenge starting on `from`. */
export function lastDay(kind: ChallengeKind, from: string, weeks: number | null): string {
  switch (kind) {
    case "week":
    case "both":
    case "miles":
    case "minutes":
    case "ball":
    case "bingo":
    case "sun":
    case "relay":
    case "match":
    case "push_ups":
    case "most_reps":
    case "deck":
    case "hang":
    case "fastest_mile":
    case "first_miles": {
      return addDays(weekStart(from), 6);
    }
    case "duel": {
      return addDays(from, (weeks ?? 4) * 7 - 1);
    }
    case "league": {
      return addDays(weekStart(from), LEAGUE_WEEKS * 7 - 1);
    }
    case "miles_race": {
      return addDays(weekStart(from), MILES_RACE_WEEKS * 7 - 1);
    }
    case "goal":
    case "miles_goal": {
      return monthEnd(from);
    }
  }
}

/** The days a new challenge runs: the ones the lifter picked, or worked out from today. */
export function spanOf(spec: ChallengeSpec, today: string): { from: string; to: string } {
  if (spec.starts === "dates") {
    return { from: spec.starts_on ?? today, to: spec.ends_on ?? today };
  }
  const from = firstDay(spec.kind, spec.starts, today);
  return { from, to: lastDay(spec.kind, from, spec.weeks) };
}

/** Every period that gets a result, in order; a league's season, or a miles race as a whole, comes last. */
export function periodsOf(challenge: { kind: ChallengeKind; startsOn: string; endsOn: string }): Period[] {
  const { kind, startsOn: from, endsOn: to } = challenge;
  if (kind !== "league" && kind !== "miles_race") {
    return [{ kind, from, to }];
  }
  const week = kind === "league" ? "league_week" : "miles_week";
  const weeks: Period[] = [];
  for (let monday = weekStart(from); monday <= to; monday = addDays(monday, 7)) {
    weeks.push({ kind: week, from: monday < from ? from : monday, to: addDays(monday, 6) });
  }
  return [...weeks, { kind: kind === "league" ? "season" : "miles_race", from, to }];
}

/** Whether a period is one week of a longer challenge, so it is the one running "this week". */
export const isWholeSpan = (period: Period): boolean => period.kind === "season" || period.kind === "miles_race";

/** Whether a day ended at least 12 hours ago in every one of the time zones. */
export function settledBy(day: string, timeZones: readonly string[], now: Date): boolean {
  const settled = new Date(now.getTime() - SETTLE_MS);
  return timeZones.every((tz) => localDate(settled, tz) > day);
}

/** Whether every member's last day of the period ended at least 12 hours ago. */
export const isDue = (period: Period, timeZones: readonly string[], now: Date): boolean =>
  settledBy(period.to, timeZones, now);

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
