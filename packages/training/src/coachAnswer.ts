// One answer from the coach's read: what holds the lifter back, the numbers
// that show it, and what was looked at and is fine.
import type { GoalSet } from "./blockGoals.ts";
import type { MuscleJob } from "./muscleJobs.ts";
import type { Muscle, MuscleGroup } from "./muscles.ts";

export type CoachKind =
  | "limit"
  | "missed"
  | "gap"
  | "losing_weight"
  | "stopping_early"
  | "short_rest"
  | "short_sleep"
  | "more_cardio"
  | "tired"
  | "more_sets"
  | "new_lift";

/** What was looked at and is fine; null when it isn't, or was never logged. */
export interface CoachCleared {
  /** Reps left at the end of most sets. */
  readonly left: number | null;
  readonly rest_s: number | null;
  /** Body weight's change a week. */
  readonly weight_lb_week: number | null;
  /** Minutes asleep a night over the last two weeks. */
  readonly sleep_min: number | null;
  /** Cardio a week over the last two weeks, in the input's own measure. */
  readonly cardio: number | null;
}

export interface CoachAnswer {
  readonly kind: CoachKind;
  readonly key: string;
  readonly group: MuscleGroup | null;
  readonly muscle: Muscle | null;
  /** What no lift in the program does. */
  readonly job: MuscleJob | null;
  readonly exercise_id: string | null;
  readonly slot_key: string | null;
  readonly area: string | null;
  /** The set the stuck lift has not beaten, and for how many weeks. */
  readonly set: GoalSet | null;
  readonly weeks: number | null;
  /** Now and suggested: sets a week, seconds of rest, pounds a week, reps left, minutes asleep, or cardio a week. */
  readonly from: number | null;
  readonly to: number | null;
  readonly cleared: CoachCleared;
}

/** An answer's own fields; the rest start empty. */
export type Draft = Pick<CoachAnswer, "kind" | "key"> & Partial<Omit<CoachAnswer, "kind" | "key" | "cleared">>;

export const EMPTY = {
  group: null,
  muscle: null,
  job: null,
  exercise_id: null,
  slot_key: null,
  area: null,
  set: null,
  weeks: null,
  from: null,
  to: null,
} as const;
