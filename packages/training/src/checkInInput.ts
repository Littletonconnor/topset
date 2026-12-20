// What a weekly check-in reads: each goal's status, each muscle's answer,
// rating shifts, stalls, records and days, all worked out by the caller from
// the same math the workout uses.
import type { GoalSet, GoalStatus } from "./blockGoals.ts";
import type { MuscleAnswer } from "./blockVolume.ts";
import type { MuscleGroup } from "./muscles.ts";

export interface CheckInGoal {
  readonly exercise_id: string;
  readonly goal: GoalSet;
  readonly status: GoalStatus;
  readonly weeks_behind: number;
  /** Check-ins in a row, this one included, that found it behind. */
  readonly behind_check_ins: number;
  /** Where its pace points by the block's end; the raised goal a reached one offers. */
  readonly projected: GoalSet | null;
}

export interface CheckInMuscle {
  readonly group: MuscleGroup;
  /** Hard sets a week the program gives it now. */
  readonly sets: number;
  /** From muscleAnswer over its lifts' last two weeks. */
  readonly answer: MuscleAnswer;
}

export interface CheckInStall {
  readonly exercise_id: string;
  /** What progression does next: the lighter set it builds back from. */
  readonly next: GoalSet;
}

export interface CheckInRecord {
  readonly exercise_id: string;
  readonly load_lb: number;
  readonly reps: number;
}

export interface CheckInInput {
  readonly goals: readonly CheckInGoal[];
  readonly muscles: readonly CheckInMuscle[];
  /** Per lift, this week's rating minus the rating at the same load × reps before. */
  readonly rating_shifts: readonly number[];
  readonly stalls: readonly CheckInStall[];
  readonly records: readonly CheckInRecord[];
  readonly days_done: number;
  readonly days_planned: number;
  /** Weeks in a row, this one included, with fewer days than planned. */
  readonly short_weeks: number;
  /** Training weeks left in the block after this one. */
  readonly weeks_left: number;
  /** Keys the lifter saw on earlier check-ins. */
  readonly seen: readonly string[];
}
