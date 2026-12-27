// What one lifter's training reads as on the Friends tab:
// days trained this week against days planned, each lift's level and
// 12-week gain, and their latest workouts. Every figure compares a lifter with
// their own plan or their own start, never with someone else's weights.
import type { RunDay } from "@topset/training/milesScore.ts";
import type { FriendTopSet, FriendWeek, LiftLevelName } from "@topset/schema/friends.ts";
import type { AthleteID, ProgramID, SessionID } from "@topset/schema/ids.ts";
import type { Effort } from "@topset/training/gameEfforts.ts";
import type { MatchMove } from "@topset/training/matchMe.ts";
import type { Exposure, LiftHistory, WorkSet } from "@topset/training/exposures.ts";
import { LEVEL_LIFTS, liftLevel } from "@topset/training/liftLevel.ts";
import { GAIN_DAYS, gainLb, gainPct, levelSet } from "@topset/training/liftStrength.ts";
import { isRpe } from "@topset/training/rpe.ts";
import { addDays, weekStart } from "@topset/training/weeks.ts";
import type { CardioDay } from "./friendOutings.ts";
import type { ActiveProgram } from "./programs.ts";

/** How far back Latest and a friend's page reach. */
export const LATEST_DAYS = 14;
export interface WorkoutHead {
  readonly id: SessionID;
  readonly name: string;
  readonly localDate: string;
  readonly minutes: number | null;
  /** When it started, to order workouts across lifters; null when only its day is known. */
  readonly startedAt: Date | null;
  readonly endedAt: Date | null;
  /** Metres covered in a workout of only runs and walks; null for any other. */
  readonly outingMetres: number | null;
  /** The program and day it was a workout of; null for one of neither. */
  readonly programId: ProgramID | null;
  readonly dayKey: string | null;
  /** A lift was in it, so it fills a plate: a workout of only cardio never does. */
  readonly lifted: boolean;
}

/** What the tab reads about a lifter beyond their training. */
export interface Profile {
  readonly display_name: string;
  readonly sex: "female" | "male" | "other" | null;
  readonly birth_year: number | null;
  readonly bodyweight_lb: number | null;
}

/** One lifter's training, loaded once for every figure on the tab. */
export interface Lifter {
  readonly id: AthleteID;
  readonly athlete: Profile;
  readonly today: string;
  readonly history: LiftHistory;
  /** What each session trained, by session id, in the order it was done. */
  readonly lifts: ReadonlyMap<string, readonly Exposure[]>;
  /** Distinct days with a finished workout, oldest first. */
  readonly days: readonly string[];
  /** The days with a lift in them: a day of only cardio isn't one. */
  readonly liftDays: readonly string[];
  /** Working sets finished on each of those days, warm-ups left out. */
  readonly liftSets: ReadonlyMap<string, number>;
  /** Each finished run's and walk's day and distance, oldest first. */
  readonly moved: readonly RunDay[];
  /** Each finished run's day and distance, oldest first. */
  readonly runs: readonly RunDay[];
  /** Each finished piece of cardio's day and time, of any kind, oldest first. */
  readonly cardio: readonly CardioDay[];
  /** Each finished workout as the games between friends read it, oldest first. */
  readonly efforts: () => readonly Effort[];
  /** The best they have done of each bodyweight move Match me can call. */
  readonly bests: () => ReadonlyMap<MatchMove, number>;
  /** Their most reps of an exercise with no weight added, from a day on; null when they did none. */
  readonly unloadedReps: (exerciseId: string, from: string) => number | null;
  readonly planned: number | null;
  /** What planned days come from: the active program, or the usual days a week. */
  readonly plan: PlanSource;
  readonly recent: readonly WorkoutHead[];
}

export interface PlanSource {
  readonly active: ActiveProgram | null;
  readonly usualDays: number;
}

export function weekOf(lifter: Lifter): FriendWeek {
  const from = weekStart(lifter.today);
  const trained = lifter.days.filter((day) => day >= from && day <= lifter.today).length;
  return { trained: Math.min(7, trained), planned: lifter.planned };
}

/** One of a lifter's sets, as a friend who may see weights reads it. */
export const sharedSet = (set: WorkSet): FriendTopSet => ({
  load_lb: set.load_lb,
  reps: set.reps,
  rpe: set.rpe !== null && isRpe(set.rpe) ? set.rpe : null,
});

export const topSetOf = (set: Exposure["top_set"]): FriendTopSet | null => (set === null ? null : sharedSet(set));

/** Percent the lift's est. max rose over 12 weeks, to a tenth. */
export const gainOf = (lifter: Lifter, liftId: string): number | null =>
  gainPct(lifter.history.get(liftId) ?? [], lifter.today);

/** The same in pounds, for the lifter and friends they share weights with. */
export const gainLbOf = (lifter: Lifter, liftId: string): number | null =>
  gainLb(lifter.history.get(liftId) ?? [], lifter.today);

/** The lift's level; null without women's or men's standards chosen, a body weight, or a qualifying set. */
export function levelOf(lifter: Lifter, liftId: string): LiftLevelName | null {
  const { sex, bodyweight_lb: bodyweightLb, birth_year: birthYear } = lifter.athlete;
  const set = levelSet(lifter.history.get(liftId) ?? [], lifter.today);
  if ((sex !== "female" && sex !== "male") || bodyweightLb === null || set === null) {
    return null;
  }
  const age = birthYear === null ? null : Number(lifter.today.slice(0, 4)) - birthYear;
  const scale = sex === "female" ? "women" : "men";
  return liftLevel({ liftId, e1rmLb: set.e1rm_lb }, { scale, bodyweightLb, age })?.level ?? null;
}

/** The level lifts this lifter logged in the last 12 weeks. */
export function liftsLogged(lifter: Lifter): string[] {
  const from = addDays(lifter.today, -GAIN_DAYS);
  return LEVEL_LIFTS.filter((id) => (lifter.history.get(id) ?? []).some((e) => e.local_date >= from));
}
