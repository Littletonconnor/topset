// "Is my RPE accurate?", checked against what the lifter did next: a set
// rated 8 or harder says how many reps were possible (reps + reps left). When
// a later set at the same or a heavier load beats that, the rating ran hard.
// Nothing here can show a rating ran easy: that needs a set to failure.
import type { Exposure } from "./exposures.ts";
import { addDays } from "./weeks.ts";

/** The check reads this many days back from `asOf`. */
export const RPE_CHECK_DAYS = 56;
/** Fewer sets rated 8 or harder than this and the check says nothing. */
export const RPE_CHECK_MIN_SETS = 3;
/** Ratings at least this hard are checked: two reps left or fewer, where people judge best. */
const CHECKED_RPE = 8;

export interface BeatenRating {
  readonly date: string;
  readonly load_lb: number;
  readonly reps: number;
  readonly rpe: number;
  /** The later set that beat it. */
  readonly beaten_on: string;
  readonly beaten_load_lb: number;
  readonly beaten_reps: number;
  /** Reps past what the rating said was possible. */
  readonly by: number;
}

export interface RpeCheck {
  /** Sets rated 8 or harder in the window. */
  readonly checked: number;
  /** Those a later set beat, most recent first. */
  readonly beaten: readonly BeatenRating[];
}

interface Rated {
  readonly date: string;
  readonly load_lb: number;
  readonly reps: number;
  readonly rpe: number;
}

/** The most a later set at the same or a heavier load went past the rating, or null. */
function beatenBy(set: Rated, later: readonly Rated[]): BeatenRating | null {
  const possible = set.reps + (10 - set.rpe);
  let best: BeatenRating | null = null;
  for (const next of later) {
    const by = next.reps - possible;
    if (next.date > set.date && next.load_lb >= set.load_lb && by > 0 && (best === null || by > best.by)) {
      best = { ...set, beaten_on: next.date, beaten_load_lb: next.load_lb, beaten_reps: next.reps, by };
    }
  }
  return best;
}

/** Null with fewer than 3 sets rated 8 or harder in the 8 weeks to `asOf`. */
export function rpeCheck(exposures: readonly Exposure[], asOf: string): RpeCheck | null {
  const from = addDays(asOf, -(RPE_CHECK_DAYS - 1));
  const sets: Rated[] = exposures
    .filter((e) => e.local_date >= from && e.local_date <= asOf)
    .flatMap((e) =>
      e.sets.flatMap((set) =>
        set.rpe === null || set.load_lb <= 0
          ? []
          : [{ date: e.local_date, load_lb: set.load_lb, reps: set.reps, rpe: set.rpe }],
      ),
    );
  const checked = sets.filter((set) => set.rpe >= CHECKED_RPE);
  if (checked.length < RPE_CHECK_MIN_SETS) {
    return null;
  }
  const beaten = checked.flatMap((set) => beatenBy(set, sets) ?? []).toReversed();
  return { checked: checked.length, beaten };
}
