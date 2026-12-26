// What the coach's read makes of the hours outside the gym: two weeks of short
// sleep, and two weeks of much more cardio. Neither is an answer on its own.
// Each needs the lifting to show it too, and the numbers say the two happened
// together, never that one caused the other. No study sets the cut-offs: they
// are Topset's own.
import type { Draft } from "./coachAnswer.ts";
import type { CoachCardio, CoachInput, CoachNight } from "./coachInput.ts";
import { about, feelsHarder, stuckLifts } from "./coachStuck.ts";
import type { MuscleGroup } from "./muscles.ts";
import { addDays } from "./weeks.ts";

/** The days that count as now, and the four weeks before them that are the usual. */
const RECENT = [14, 0] as const;
const USUAL = [42, 14] as const;
/** Nights needed of the last 14, and of the 28 before. */
export const RECENT_NIGHTS = 10;
export const USUAL_NIGHTS = 14;
/** Less than this is a watch taken off, not a night. */
export const NIGHT_MIN = 180;
/** An hour under the usual, or less than six hours, is short. */
export const UNDER_USUAL_MIN = 60;
export const SHORT_NIGHT_MIN = 360;
/** What to aim for without a usual that is enough. */
export const ENOUGH_SLEEP_MIN = 420;
/** Cardio up by this share is much more. */
const MORE_CARDIO = 4 / 3;
/** Fewer pieces than this in two weeks is too little to tire anyone. */
export const RECENT_CARDIO = 4;
/** Weeks of the four before with any cardio, for there to be a usual. */
export const USUAL_CARDIO_WEEKS = 3;

const LEGS: ReadonlySet<MuscleGroup | null> = new Set(["quads", "hamstrings", "glutes"]);

/** The ones from one stretch of days before the week's end: `[14, 7]` is from 14 days before it until 7. */
function span<T extends { readonly local_date: string }>(
  all: readonly T[],
  weekEnd: string,
  [back, until]: readonly [number, number],
): T[] {
  const [from, to] = [addDays(weekEnd, -back), addDays(weekEnd, -until)];
  return all.filter((one) => one.local_date > from && one.local_date <= to);
}

function total(pieces: readonly CoachCardio[]): number {
  return pieces.reduce((sum, p) => sum + p.amount, 0);
}

function mean(nights: readonly CoachNight[]): number {
  return nights.reduce((sum, n) => sum + n.minutes, 0) / Math.max(1, nights.length);
}

export interface SleepRead {
  /** Minutes a night over the last two weeks. */
  readonly recent: number;
  /** The same over the four weeks before; null with too few nights to say. */
  readonly usual: number | null;
  /** How many of the two weeks were short. */
  readonly short_weeks: number;
}

/** Two weeks of sleep against the usual; null with too few nights to say. */
export function sleepRead(input: Pick<CoachInput, "nights" | "week_end">): SleepRead | null {
  const nights = input.nights.filter((n) => n.minutes >= NIGHT_MIN);
  const recent = span(nights, input.week_end, RECENT);
  if (recent.length < RECENT_NIGHTS) {
    return null;
  }
  const before = span(nights, input.week_end, USUAL);
  const usual = before.length >= USUAL_NIGHTS ? Math.round(mean(before)) : null;
  const weeks = [span(recent, input.week_end, [7, 0]), span(recent, input.week_end, [14, 7])];
  const short_weeks = weeks.filter((week) => {
    const slept = Math.round(mean(week));
    return slept < SHORT_NIGHT_MIN || (usual !== null && slept <= usual - UNDER_USUAL_MIN);
  }).length;
  return { recent: Math.round(mean(recent)), usual, short_weeks };
}

/** Two short weeks while a big lift is stuck, the same weights feel harder, or the lifter is losing fat on purpose. */
export function shortSleep(input: CoachInput): Draft[] {
  const sleep = sleepRead(input);
  if (sleep === null || sleep.short_weeks < 2) {
    return [];
  }
  const big = stuckLifts(input).find((s) => s.lift.compound);
  if (big === undefined && feelsHarder(input) === null && !input.losing_on_purpose) {
    return [];
  }
  const { recent, usual } = sleep;
  const to = usual !== null && usual >= SHORT_NIGHT_MIN ? usual : ENOUGH_SLEEP_MIN;
  return [{ kind: "short_sleep", key: "short_sleep", ...(big === undefined ? {} : about(big)), from: recent, to }];
}

/** The nights' average when neither week was short. */
export function sleepCleared(input: CoachInput): number | null {
  const sleep = sleepRead(input);
  return sleep?.short_weeks === 0 ? sleep.recent : null;
}

export interface CardioRead {
  /** A week, over the last two and over the four before. */
  readonly recent: number;
  readonly before: number;
  /** Much more than the usual, and enough of it to matter. */
  readonly more: boolean;
}

/** Two weeks of cardio against the four before; null with none lately. */
export function cardioRead(input: Pick<CoachInput, "cardio" | "week_end">): CardioRead | null {
  const now = span(input.cardio, input.week_end, RECENT);
  const recent = total(now) / 2;
  if (recent <= 0) {
    return null;
  }
  const before = total(span(input.cardio, input.week_end, USUAL)) / 4;
  const weeks = [14, 21, 28, 35].filter((ago) => span(input.cardio, input.week_end, [ago + 7, ago]).length > 0).length;
  const usual = weeks >= USUAL_CARDIO_WEEKS && now.length >= RECENT_CARDIO;
  return { recent, before, more: usual && recent >= before * MORE_CARDIO };
}

/** Much more cardio while a leg lift is stuck. */
export function cardio(input: CoachInput): Draft[] {
  const read = cardioRead(input);
  const leg = stuckLifts(input).find((s) => LEGS.has(s.lift.group));
  return read?.more === true && leg !== undefined
    ? [{ kind: "more_cardio", key: "more_cardio", ...about(leg), from: read.before, to: read.recent }]
    : [];
}

/** Cardio a week when it is no more than the usual allows. */
export function cardioCleared(input: CoachInput): number | null {
  const read = cardioRead(input);
  return read !== null && read.recent < read.before * MORE_CARDIO ? read.recent : null;
}
