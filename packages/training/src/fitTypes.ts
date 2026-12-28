// The shapes the program fit check reads and returns.
import type { Muscle } from "./muscles.ts";

export type FitWeekday = "mon" | "tue" | "wed" | "thu" | "fri" | "sat" | "sun";

export interface FitExercise {
  readonly id: string;
  /** "Overhead press". */
  readonly name: string;
  readonly sets: number;
  /** The catalog's movement pattern, or null for a lift without one. */
  readonly movement_pattern: string | null;
  readonly primary_muscles: readonly string[];
  readonly secondary_muscles: readonly string[];
  /** Equipment it needs that the lifter's gym doesn't list: ["cable"]. */
  readonly missing_equipment: readonly string[];
  /** The lifter took it out of their gym. */
  readonly removed?: boolean;
}

export interface FitDay {
  readonly name: string;
  readonly weekday: FitWeekday | null;
  /** About how long the day takes, from each side's own estimate. */
  readonly minutes: number;
  readonly exercises: readonly FitExercise[];
}

export interface FitInput {
  readonly weeks: number;
  readonly goal: "strength" | "muscle" | "general";
  readonly schedule: "set_days" | "any_days";
  readonly days: readonly FitDay[];
  readonly lifter: {
    /** The days the lifter trains; empty when they haven't said. */
    readonly weekdays: readonly FitWeekday[];
    /** The session length; null for no limit. */
    readonly session_minutes: number | null;
    readonly experience: "new" | "intermediate" | "advanced";
    readonly constraints: readonly { readonly area: string; readonly note: string }[];
  };
  /** The gym the program runs in, or null when none is set up. */
  readonly gym: { readonly name: string } | null;
  /** Up to two muscles the block brings up. */
  readonly focus: readonly Muscle[];
  /** Lifts in the program the lifter has never logged. */
  readonly new_lifts: number;
}

export type FitCheck = "days" | "time" | "kit" | "limit" | "volume" | "focus" | "new_lifts";

/** One row of the fit check: fix rows count toward "N things to fix". */
export interface FitRow {
  readonly check: FitCheck;
  /** "Days", "Time", "Equipment", "Left shoulder", "Sets per muscle", "Side delts", "New lifts". */
  readonly title: string;
  /** "About 72 min on Pull. Yours are 60." */
  readonly detail: string;
  readonly status: "ok" | "fix" | "note";
  /** The one change that fixes it: "Drop 3 sets from Pull". Null when none or nothing to fix. */
  readonly fix: string | null;
}

export interface FitResult {
  readonly fits: boolean;
  readonly to_fix: number;
  /** "Fits your week" or "2 things to fix". */
  readonly headline: string;
  readonly rows: readonly FitRow[];
}
