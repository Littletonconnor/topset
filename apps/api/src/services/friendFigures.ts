// What one lifter's training reads as on the Friends tab:
// days trained this week against days planned, each lift's level and
// 12-week gain, and their latest workouts. Every figure compares a lifter with
// their own plan or their own start, never with someone else's weights.
import type { RunDay } from "@topset/training/milesScore.ts";
import type { FriendTopSet, FriendWeek, LiftLevelName } from "@topset/schema/friends.ts";
import type { AthleteID, SessionID } from "@topset/schema/ids.ts";
import { epleyRir } from "@topset/training/e1rm.ts";
import type { Exposure, LiftHistory } from "@topset/training/exposures.ts";
import { LEVEL_LIFTS, liftLevel } from "@topset/training/liftLevel.ts";
import { isRpe, rirFromRpe } from "@topset/training/rpe.ts";
import { addDays, weekStart } from "@topset/training/weeks.ts";
import type { CardioDay } from "./friendOutings.ts";
import type { ActiveProgram } from "./programs.ts";

/** How far back Latest and a friend's page reach. */
export const LATEST_DAYS = 14;
/** The window a lift's gain is measured over, and that a lift must be logged in to show. */
export const GAIN_DAYS = 84;
/**
 * Sets that earn a level: this recent, at most 10 reps, at RPE 8 or harder.
 * Also how far back a friend's history loads, so a new best is the best in
 * this window and a long history costs the tab nothing.
 */
export const LEVEL_DAYS = 182;
const LEVEL_MAX_REPS = 10;
const LEVEL_MIN_RPE = 8;

export interface WorkoutHead {
  readonly id: SessionID;
  readonly name: string;
  readonly localDate: string;
  readonly minutes: number | null;
  /** When it started, to order workouts across lifters; null when only its day is known. */
  readonly startedAt: Date | null;
  /** Metres covered in a workout of only runs and walks; null for any other. */
  readonly outingMetres: number | null;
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

export const topSetOf = (set: Exposure["top_set"]): FriendTopSet | null =>
  set === null
    ? null
    : { load_lb: set.load_lb, reps: set.reps, rpe: set.rpe !== null && isRpe(set.rpe) ? set.rpe : null };

const best = (exposures: readonly Exposure[]): number | null =>
  exposures.reduce<number | null>(
    (top, e) => (e.e1rm_lb !== null && (top === null || e.e1rm_lb > top) ? e.e1rm_lb : top),
    null,
  );

const inSpan = (exposures: readonly Exposure[], from: string, to: string) =>
  exposures.filter((e) => e.local_date >= from && e.local_date <= to);

/** Percent the lift's est. max rose over 12 weeks, to a tenth: the last 4 weeks' best over the best of the 4 weeks before the 12. */
export function gainOf(lifter: Lifter, liftId: string): number | null {
  const exposures = lifter.history.get(liftId) ?? [];
  const now = best(inSpan(exposures, addDays(lifter.today, -27), lifter.today));
  const then = best(inSpan(exposures, addDays(lifter.today, -GAIN_DAYS - 27), addDays(lifter.today, -GAIN_DAYS)));
  return now === null || then === null || then <= 0 ? null : Math.round((now / then - 1) * 1000) / 10;
}

function levelE1rm(lifter: Lifter, liftId: string): number | null {
  let top: number | null = null;
  for (const exposure of inSpan(lifter.history.get(liftId) ?? [], addDays(lifter.today, -LEVEL_DAYS), lifter.today)) {
    for (const set of exposure.sets) {
      if (set.rpe !== null && isRpe(set.rpe) && set.rpe >= LEVEL_MIN_RPE && set.reps <= LEVEL_MAX_REPS) {
        const e1rm = epleyRir(set.load_lb, set.reps, rirFromRpe(set.rpe));
        top = top === null || e1rm > top ? e1rm : top;
      }
    }
  }
  return top;
}

/** The lift's level; null without women's or men's standards chosen, a body weight, or a qualifying set. */
export function levelOf(lifter: Lifter, liftId: string): LiftLevelName | null {
  const { sex, bodyweight_lb: bodyweightLb, birth_year: birthYear } = lifter.athlete;
  const e1rmLb = levelE1rm(lifter, liftId);
  if ((sex !== "female" && sex !== "male") || bodyweightLb === null || e1rmLb === null) {
    return null;
  }
  const age = birthYear === null ? null : Number(lifter.today.slice(0, 4)) - birthYear;
  const scale = sex === "female" ? "women" : "men";
  return liftLevel({ liftId, e1rmLb }, { scale, bodyweightLb, age })?.level ?? null;
}

/** The level lifts this lifter logged in the last 12 weeks. */
export function liftsLogged(lifter: Lifter): string[] {
  const from = addDays(lifter.today, -GAIN_DAYS);
  return LEVEL_LIFTS.filter((id) => (lifter.history.get(id) ?? []).some((e) => e.local_date >= from));
}
