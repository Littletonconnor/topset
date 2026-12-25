// Challenges between friends: a week, a lift duel, a
// weekly league, a goal together, a weekly miles duel, a monthly miles goal, a 4-week miles race and a week of cardio minutes, their results, past challenges, the
// trophy case and the record between two lifters. Scores are the server's;
// the phone shows them. Nothing here reaches MCP.
import { z } from "zod";
import { AthleteID, ChallengeID } from "./ids.ts";
import { LocalDate } from "./primitives.ts";
import { Outcome, TrophyCount, TrophyKind } from "./challengeParts.ts";
import { LiftLevelName } from "./friends.ts";

export const ChallengeKind = z.enum([
  "week",
  "duel",
  "league",
  "goal",
  "miles",
  "miles_goal",
  "miles_race",
  "both",
  "minutes",
]);

/** A new challenge. The phone makes the id, so sending it again changes nothing. */
export const ChallengeSpec = z.object({
  id: ChallengeID,
  kind: ChallengeKind,
  /** 1 to 9 friends for a week, duel, miles duel or cardio minutes; one for a week together; 2 to 11 for a league or goal; 1 to 29 for a miles goal or miles race. */
  friend_ids: z.array(AthleteID).min(1).max(29),
  /** The duel's lift; null otherwise. */
  exercise_id: z.string().nullable(),
  /** A duel runs 4 or 8 weeks unless it has dates; other kinds ignore it. */
  weeks: z.union([z.literal(4), z.literal(8)]).nullable(),
  /**
   * This week, counting everything since Monday; now, with each plan cut to
   * the days left; the next Monday (the 1st for a goal); or on `dates` the
   * lifter picked, which an answer never moves.
   */
  starts: z.enum(["this_week", "now", "monday", "dates"]),
  /** The first and last day, for a week, duel, miles duel or cardio minutes that starts on dates; null otherwise. */
  starts_on: LocalDate.nullable().default(null),
  ends_on: LocalDate.nullable().default(null),
  /** The challenge this is a rematch of. */
  rematch_of: ChallengeID.nullable(),
  /** A miles goal's distance in metres; null suggests last month's plus 5%. Other kinds ignore it. */
  goal_m: z.number().positive().max(10_000_000).nullable().default(null),
  /** A miles duel scored as a percent of each runner's usual week. Other kinds ignore it. */
  even: z.boolean().default(false),
});

export const ChallengeMember = z.object({
  athlete_id: AthleteID,
  display_name: z.string(),
  me: z.boolean(),
  state: z.enum(["invited", "joined", "left"]),
  /** Points so far (week, league), pace (duel), metres or percent (miles duel), metres this week (miles race), whole minutes of cardio (minutes); null for a goal or before it starts. */
  score: z.number().nullable(),
  /** Metres run so far in a miles duel or miles goal, or this week in a miles race; null for other kinds. */
  metres: z.number().nullable().default(null),
  /** A duel's gain above the start, in percent to a tenth. */
  gain_pct: z.number().nullable(),
  /** A duel's level at the start. */
  level: LiftLevelName.nullable(),
  /** Days of plan trained and planned so far, for a week, a league or a goal; null for a duel or runs. */
  trained: z.number().int().nullable(),
  planned: z.number().int().nullable(),
  /** Working sets done, never past the plan, and planned, for a week between two; null otherwise and before races counted sets. */
  sets: z.number().int().nullable().default(null),
  planned_sets: z.number().int().nullable().default(null),
  /** The days trained so far in the running week (week, league) or month (goal); null for other kinds. */
  days: z.array(LocalDate).nullable().default(null),
  /** A duel's gain at the end of each week so far, the running week last, in percent; null for other kinds. */
  gain_weeks: z.array(z.number()).nullable().default(null),
  /** A duel's usual gain over its whole length at this member's level, in percent: a pace of 1×. */
  usual_pct: z.number().nullable().default(null),
  /** Weeks won so far in a league or miles race; null for other kinds. */
  weeks_won: z.number().int().nullable().default(null),
  /** A league's season points (the best 10 weeks); null for other kinds. */
  season_points: z.number().nullable().default(null),
  /** Metres run over a miles race so far, which decides it; null for other kinds. */
  total_m: z.number().nullable().default(null),
});

/** One of the top three in a league's or miles race's last finished week; a race scores in metres. */
export const WeekPlace = z.object({
  athlete_id: AthleteID,
  display_name: z.string(),
  me: z.boolean(),
  score: z.number(),
  /** 1 to 3; people who tie share a place. */
  place: z.number().int().min(1),
});

/** A league's last finished week: when it ran and its top three. */
export const LastWeek = z.object({ from: LocalDate, to: LocalDate, places: z.array(WeekPlace) });

export const Challenge = z.object({
  id: ChallengeID,
  kind: ChallengeKind,
  exercise_id: z.string().nullable(),
  starts_on: LocalDate,
  ends_on: LocalDate,
  /** Invited: waiting on the reader or on the friend. Running: started or starting on starts_on. */
  state: z.enum(["invited", "running"]),
  invited_by: AthleteID,
  /** The reader can still pause it: once each, for illness or injury. */
  can_pause: z.boolean(),
  /** A miles goal's distance in metres. */
  goal_m: z.number().nullable().default(null),
  /** A miles duel scored as a percent of each runner's usual week. */
  even: z.boolean().default(false),
  /** A week, duel, miles duel or cardio minutes started with more than one friend: it starts with the first yes, and each member leaves on their own. */
  several: z.boolean().default(false),
  members: z.array(ChallengeMember),
  /** A league's or miles race's last finished week, once one has finished; null otherwise. */
  last_week: LastWeek.nullable().default(null),
});

export const ResultMember = z.object({
  athlete_id: AthleteID,
  /** "A former friend" once removed, blocked or gone. */
  display_name: z.string(),
  me: z.boolean(),
  /** As a running challenge's score: whole minutes for cardio minutes. */
  score: z.number(),
  /** A duel's gain, or an evened miles duel's percent of the runner's usual week. */
  gain_pct: z.number().nullable(),
  /** Metres run, for a miles duel, a miles goal or a miles race. */
  metres: z.number().nullable().default(null),
  /** Days trained and planned, and which days, for a week, a league week or a goal; null otherwise. */
  trained: z.number().int().nullable().default(null),
  planned: z.number().int().nullable().default(null),
  days: z.array(LocalDate).nullable().default(null),
  /** Working sets done, never past the plan, and planned, for a week between two; null otherwise and before races counted sets. */
  sets: z.number().int().nullable().default(null),
  planned_sets: z.number().int().nullable().default(null),
  outcome: Outcome,
});

/** One finished week, duel, league week, season or goal, stored once and never changed. */
export const ChallengeResult = z.object({
  challenge_id: ChallengeID,
  kind: z.enum([
    "week",
    "duel",
    "league_week",
    "season",
    "goal",
    "miles",
    "miles_goal",
    "miles_week",
    "miles_race",
    "both",
    "minutes",
  ]),
  exercise_id: z.string().nullable(),
  from: LocalDate,
  to: LocalDate,
  /** The reader's outcome; for a goal, won means reached. */
  outcome: Outcome,
  trophies: z.array(TrophyKind),
  /** Started with more than one friend: everyone level at the top won it. */
  several: z.boolean().default(false),
  members: z.array(ResultMember),
});

export const Challenges = z.object({
  /** Waiting on an answer, from the reader or a friend. */
  invites: z.array(Challenge),
  running: z.array(Challenge),
  /** Finished, newest first, the last 12 months. */
  past: z.array(ChallengeResult),
  trophies: z.array(TrophyCount),
});

export type ChallengeKind = z.infer<typeof ChallengeKind>;
export type ChallengeSpec = z.infer<typeof ChallengeSpec>;
export type ChallengeMember = z.infer<typeof ChallengeMember>;
export type WeekPlace = z.infer<typeof WeekPlace>;
export type LastWeek = z.infer<typeof LastWeek>;
export type Challenge = z.infer<typeof Challenge>;
export type ResultMember = z.infer<typeof ResultMember>;
export type ChallengeResult = z.infer<typeof ChallengeResult>;
export type Challenges = z.infer<typeof Challenges>;
