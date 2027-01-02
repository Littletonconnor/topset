// A friend's page: them beside the reader, every lift they do and their
// workouts, each filtered by the friend's sharing switches.
import { z } from "zod";
import { HeadToHead, TrophyCount } from "./challengeParts.ts";
import { FriendOfFriend } from "./findPeople.ts";
import { Friend, FriendWorkout, LiftLevelName } from "./friends.ts";
import { Lb, LocalDate } from "./primitives.ts";

export const SharedLift = z.object({
  exercise_id: z.string(),
  mine: LiftLevelName.nullable(),
  theirs: LiftLevelName.nullable(),
  /** Percent each one's est. max rose in 12 weeks; null with no set 12 weeks ago. */
  my_gain_pct: z.number().nullable().default(null),
  their_gain_pct: z.number().nullable().default(null),
  /** Done for weight and reps, so they can race on it. */
  can_race: z.boolean().default(false),
});

/** The weight a lift's page leads with, the best of the last three workouts, and where it was before. */
export const LiftWeight = z.object({
  load_lb: Lb,
  /** Null with one workout, none in 4 weeks, or while the friend keeps their days private. */
  was: z
    .object({
      load_lb: Lb,
      /** The first of the month it is read at the end of, or the lift's first day. */
      since: LocalDate,
      whole_month: z.boolean(),
    })
    .nullable(),
});

/** One of a friend's lifts, as a row of the list on their page. */
export const TrainedLift = z.object({
  exercise_id: z.string(),
  /** The day they last trained it, only when the friend shares days. */
  last_date: LocalDate.nullable(),
  /** The latest est. max, only when the friend shares weights. */
  e1rm_lb: Lb.nullable(),
  /** Only when the friend shares weights; null for a lift done with none. */
  weight: LiftWeight.nullable().default(null),
  /** Percent the est. max rose in 12 weeks; null with no set 12 weeks ago. */
  gain_pct: z.number().nullable(),
});

export const FriendPage = z.object({
  friend: Friend,
  /** Weeks and duels between the reader and this friend. */
  record: HeadToHead,
  /** This friend's trophy case. */
  trophies: z.array(TrophyCount),
  /** Days trained last calendar month; null when they don't share days. */
  last_month_days: z.number().int().nullable(),
  lifts: z.array(SharedLift),
  /**
   * Every weighted lift this friend trained in the last 12 weeks; empty while they keep their strength
   * private. The last one trained comes first, or A to Z while they keep their days private.
   */
  trained: z.array(TrainedLift).default([]),
  workouts: z.array(FriendWorkout),
  /**
   * This friend's friends: people the reader could ask first, then the friends they share, the reader last.
   * Only those who let friends of friends see them. Null while this friend doesn't.
   */
  friends: z.array(FriendOfFriend).nullable().default(null),
  /**
   * How many friends they have, the reader included. It also counts those whose app hasn't told them about friends of
   * friends yet, who aren't in `friends`, and never someone who turned that off. Null once this friend has.
   */
  friends_count: z.number().int().min(1).nullable().default(null),
  /** Runs the reader and this friend ran together this month, and their distance; null before any. */
  runs_together: z
    .object({ runs: z.number().int().min(1), metres: z.number() })
    .nullable()
    .default(null),
});

export type LiftWeight = z.infer<typeof LiftWeight>;
export type TrainedLift = z.infer<typeof TrainedLift>;
export type FriendPage = z.infer<typeof FriendPage>;
