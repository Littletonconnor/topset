// One lift's strength figures: the set that earns its level, and how much
// stronger it got in 12 weeks. The server works them out for friends and the
// phone for the lifter's own page, so both read one set of rules.
import { epleyRir } from "./e1rm.ts";
import type { Exposure, WorkSet } from "./exposures.ts";
import { isRpe, rirFromRpe } from "./rpe.ts";
import { addDays } from "./weeks.ts";

/** The window a lift's gain is measured over. */
export const GAIN_DAYS = 84;
/** Each end of that window is the best of this many days. */
const GAIN_SPAN = 28;
/** Sets that earn a level: this recent, at most 10 reps, at RPE 8 or harder. */
export const LEVEL_DAYS = 182;
const LEVEL_MAX_REPS = 10;
const LEVEL_MIN_RPE = 8;

/** The parts of a day's work on a lift these figures read. */
export type StrengthDay = Pick<Exposure, "local_date" | "e1rm_lb" | "sets">;

/** The set a level comes from. */
export interface LevelSet extends WorkSet {
  readonly e1rm_lb: number;
  readonly local_date: string;
}

/** The estimated max of a set hard enough to earn a level; null for any other. */
function earnedMax(set: WorkSet): number | null {
  if (set.rpe === null || !isRpe(set.rpe) || set.rpe < LEVEL_MIN_RPE || set.reps > LEVEL_MAX_REPS) {
    return null;
  }
  return epleyRir(set.load_lb, set.reps, rirFromRpe(set.rpe));
}

/** The highest estimated max from a set hard enough to tell; the earlier one on a tie. */
export function levelSet(days: readonly StrengthDay[], today: string): LevelSet | null {
  const from = addDays(today, -LEVEL_DAYS);
  let top: LevelSet | null = null;
  for (const day of days.filter((each) => each.local_date >= from && each.local_date <= today)) {
    for (const set of day.sets) {
      const e1rm = earnedMax(set);
      if (e1rm !== null && (top === null || e1rm > top.e1rm_lb)) {
        top = { load_lb: set.load_lb, reps: set.reps, rpe: set.rpe, e1rm_lb: e1rm, local_date: day.local_date };
      }
    }
  }
  return top;
}

const best = (days: readonly StrengthDay[], from: string, to: string): number | null =>
  days.reduce<number | null>(
    (top, day) =>
      day.e1rm_lb !== null && day.local_date >= from && day.local_date <= to && (top === null || day.e1rm_lb > top)
        ? day.e1rm_lb
        : top,
    null,
  );

/** Both ends of the 12 weeks: the last 4 weeks' best, and the best of the 4 weeks before the 12. */
function ends(days: readonly StrengthDay[], today: string): { now: number; before: number } | null {
  const now = best(days, addDays(today, 1 - GAIN_SPAN), today);
  const before = best(days, addDays(today, 1 - GAIN_SPAN - GAIN_DAYS), addDays(today, -GAIN_DAYS));
  return now === null || before === null || before <= 0 ? null : { now, before };
}

/** Percent the est. max rose over 12 weeks, to a tenth. */
export function gainPct(days: readonly StrengthDay[], today: string): number | null {
  const span = ends(days, today);
  return span === null ? null : Math.round((span.now / span.before - 1) * 1000) / 10;
}

/** The same in pounds, to a tenth. */
export function gainLb(days: readonly StrengthDay[], today: string): number | null {
  const span = ends(days, today);
  return span === null ? null : Math.round((span.now - span.before) * 10) / 10;
}
