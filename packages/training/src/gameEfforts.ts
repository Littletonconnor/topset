// What the games between friends read of someone's training: each finished
// workout, when it ended and what was in it. Passing the ball, a bingo card,
// the sun and a relay are all worked out from these, so none of them can
// disagree about whether a workout counts.

/** Cardio this long counts as a workout does. */
export const CARDIO_COUNTS_S = 20 * 60;

export interface Effort {
  /** When it finished, as an ISO instant; the start of its day when only the day is known. */
  readonly at: string;
  readonly local_date: string;
  /** The hour it started, where they live; null when only its day is known. */
  readonly hour: number | null;
  /** It had a lift in it. */
  readonly lifted: boolean;
  /** Working sets of lifting. */
  readonly sets: number;
  readonly cardio_s: number;
  /** Metres walked and run. */
  readonly metres: number;
  /** A new best est. max on any lift. */
  readonly new_best: boolean;
  /** An exercise they hadn't done in the last six months. */
  readonly new_exercise: boolean;
}

/** A workout with a lift in it, or 20 minutes of any cardio. */
export const counts = (effort: Effort): boolean => effort.lifted || effort.cardio_s >= CARDIO_COUNTS_S;

/** The days with a workout that counts, oldest first. */
export const countingDays = (efforts: readonly Effort[]): string[] =>
  [...new Set(efforts.filter(counts).map((effort) => effort.local_date))].toSorted();
