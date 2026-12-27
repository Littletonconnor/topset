// The leaderboard across the reader and their friends: challenges won, who
// holds each record, the weeks each finished their plan and their new bests.
// Each friend's figures pass their own sharing switches. Trophies count from
// the first challenge; everything else covers the last 13 weeks.
import { z } from "zod";
import { TrophyCount } from "./challengeParts.ts";
import { FriendTopSet } from "./friends.ts";
import { AthleteID } from "./ids.ts";
import { Lb, LocalDate } from "./primitives.ts";

/** Weeks on the leaderboard, this one included. */
export const LEADER_WEEKS = 13;

export const Leader = z.object({
  athlete_id: AthleteID,
  display_name: z.string(),
  me: z.boolean(),
  /** One for each challenge won, the kind won most first. */
  trophies: z.array(TrophyCount),
  /** Whether they finished their plan in each week, oldest first, this week last; null when they don't share days. */
  weeks: z.array(z.boolean()).length(LEADER_WEEKS).nullable(),
  /** New est. max bests, one a lift a day; null when they don't share their strength. */
  new_bests: z.number().int().min(0).nullable(),
});

export const LeaderRecordKind = z.enum(["lift", "pull_ups", "most_added", "fastest_mile", "longest_outing"]);

/** One lifter's best at a record. */
export const RecordEntry = z.object({
  athlete_id: AthleteID,
  /** Pounds for a lift or the most added to one, reps, seconds for a mile, or metres. */
  value: z.number().positive(),
  /** The set an est. max comes from. */
  set: FriendTopSet.nullable(),
  /** The lift added to most; null for every other record. */
  exercise_id: z.string().nullable(),
  /** The day of a mile, a run or a walk; null for a lift. */
  local_date: LocalDate.nullable(),
});

export const LeaderRecord = z.object({
  kind: LeaderRecordKind,
  /** The lift whose est. max it ranks; null for every other record. */
  exercise_id: z.string().nullable(),
  /** The best first. Never empty: a record nobody holds isn't sent. */
  entries: z.array(RecordEntry).min(1),
  /** Friends who keep the figure private. Someone whose weights are yet to show is left out, as with no entry. */
  private: z.array(AthleteID),
});

/** A new best, from someone who shares their days and weights. */
export const LeaderBest = z.object({
  athlete_id: AthleteID,
  exercise_id: z.string(),
  local_date: LocalDate,
  e1rm_lb: Lb,
  was_lb: Lb,
});

export const FriendLeaderboard = z.object({
  /** The Monday of the first week. */
  from: LocalDate,
  /** The reader first, then friends by name. Empty when there are no friends. */
  people: z.array(Leader),
  records: z.array(LeaderRecord),
  /** The latest new bests, newest first. */
  bests: z.array(LeaderBest),
});

export type Leader = z.infer<typeof Leader>;
export type RecordEntry = z.infer<typeof RecordEntry>;
export type LeaderRecord = z.infer<typeof LeaderRecord>;
export type LeaderBest = z.infer<typeof LeaderBest>;
export type FriendLeaderboard = z.infer<typeof FriendLeaderboard>;
