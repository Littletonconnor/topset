// The weight a friend's lift leads with in the list on their page, and how far
// it has come. It is the number the lift's own page shows, so these rules are
// the phone's `LiftNumber` and `LiftGain`: change both together.
import type { LiftWeight } from "@topset/schema/friendPage.ts";
import type { Exposure } from "@topset/training/exposures.ts";
import { addDays, daysBetween } from "@topset/training/weeks.ts";

/** The parts of a day's work on a lift the number is read from. */
export type WeightDay = Pick<Exposure, "local_date" | "top_set">;

interface Point {
  readonly date: string;
  readonly lb: number;
}

/** The number is the best of this many workouts, so one easy day never looks like lost strength. */
const RECENT = 3;
/** Days off that start the number afresh. */
const BREAK_DAYS = 21;
/** A lift left alone this long says when it was last done, not how it is going. */
const LATELY_DAYS = 28;
/** A day under this share of the heaviest of the two either side is light, such as warm-ups alone. */
const LIGHT_SHARE = 0.6;
const NEIGHBOURS = 2;

function steadyPoints(days: readonly WeightDay[]): Point[] {
  const all = days.flatMap((day) => (day.top_set === null ? [] : [{ date: day.local_date, lb: day.top_set.load_lb }]));
  return all.filter((point, index) => {
    const near = [
      ...all.slice(Math.max(0, index - NEIGHBOURS), index),
      ...all.slice(index + 1, index + 1 + NEIGHBOURS),
    ];
    return point.lb >= Math.max(0, ...near.map((other) => other.lb)) * LIGHT_SHARE;
  });
}

/** The best of the last three workouts, none from before a break; null with no workout. */
function current(points: readonly Point[]): number | null {
  const back = points.findLastIndex((point, index) => {
    const before = points[index - 1];
    return before !== undefined && daysBetween(before.date, point.date) >= BREAK_DAYS;
  });
  const recent = points.slice(Math.max(back, 0)).slice(-RECENT);
  return recent.length === 0 ? null : Math.max(...recent.map((point) => point.lb));
}

/** The first of the month `back` months before the one `date` is in. */
function monthStart(date: string, back: number): string {
  const month = Number(date.slice(0, 4)) * 12 + Number(date.slice(5, 7)) - 1 - back;
  return `${Math.floor(month / 12)}-${String((month % 12) + 1).padStart(2, "0")}-01`;
}

/** Where the weight stood two months ago, or one for someone newer, else on the first day. */
function startOf(points: readonly Point[], today: string): LiftWeight["was"] {
  for (const back of [2, 1]) {
    const earlier = points.filter((point) => point.date < monthStart(today, back - 1));
    const lb = earlier.length < points.length ? current(earlier) : null;
    if (lb !== null) {
      return { load_lb: lb, since: monthStart(today, back), whole_month: true };
    }
  }
  const [first] = points;
  return first === undefined ? null : { load_lb: first.lb, since: first.date, whole_month: false };
}

/**
 * The weight lifted lately, from a lift's days, oldest first; null when it is done with none.
 * Where it was says when they trained, so it is left out for a friend who keeps their days private.
 */
export function friendWeight(days: readonly WeightDay[], today: string, sharesDays: boolean): LiftWeight | null {
  const steady = steadyPoints(days);
  const last = steady.at(-1);
  if (last === undefined || last.lb <= 0) {
    return null;
  }
  const points = steady.filter((point) => point.lb > 0);
  const now = current(points);
  if (now === null) {
    return null;
  }
  const moves = sharesDays && points.length > 1 && last.date >= addDays(today, -LATELY_DAYS);
  return { load_lb: now, was: moves ? startOf(points, today) : null };
}
