// Challenges between friends (RFC 0030, parts 6 and 10): a week, a lift duel, a
// weekly league, a goal together, a weekly miles duel and a monthly miles goal, their results, past challenges, the
// trophy case and the record between two lifters. Scores are the server's;
// the phone shows them. Nothing here reaches MCP.
import { z } from "zod";
import { AthleteID, ChallengeID } from "./ids.ts";
import { LocalDate } from "./primitives.ts";
import { Outcome, TrophyCount, TrophyKind } from "./challengeParts.ts";
import { LiftLevelName } from "./friends.ts";

export const ChallengeKind = z.enum(["week", "duel", "league", "goal", "miles", "miles_goal"]);

/** A new challenge. The phone makes the id, so sending it again changes nothing. */
export const ChallengeSpec = z.object({
  id: ChallengeID,
  kind: ChallengeKind,
  /** One friend for a week, duel or miles duel; 2 to 11 for a league or goal; 1 to 29 for a miles goal. */
  friend_ids: z.array(AthleteID).min(1).max(29),
  /** The duel's lift; null otherwise. */
  exercise_id: z.string().nullable(),
  /** A duel runs 4 or 8 weeks; other kinds ignore it. */
  weeks: z.union([z.literal(4), z.literal(8)]).nullable(),
  /** Now, with each plan cut to the days left, or the next Monday (the 1st for a goal). */
  starts: z.enum(["now", "monday"]),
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
  /** Points so far (week, league), pace (duel), metres or percent (miles duel); null for a goal or before it starts. */
  score: z.number().nullable(),
  /** Metres run so far in a miles duel or miles goal; null for other kinds. */
  metres: z.number().nullable().default(null),
  /** A duel's gain above the start, in percent to a tenth. */
  gain_pct: z.number().nullable(),
  /** A duel's level at the start. */
  level: LiftLevelName.nullable(),
  /** Days of plan trained and planned so far, for a week, a league or a goal; null for a duel or runs. */
  trained: z.number().int().nullable(),
  planned: z.number().int().nullable(),
});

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
  members: z.array(ChallengeMember),
});

export const ResultMember = z.object({
  athlete_id: AthleteID,
  /** "A former friend" once removed, blocked or gone. */
  display_name: z.string(),
  me: z.boolean(),
  score: z.number(),
  /** A duel's gain, or an evened miles duel's percent of the runner's usual week. */
  gain_pct: z.number().nullable(),
  /** Metres run, for a miles duel or a miles goal. */
  metres: z.number().nullable().default(null),
  outcome: Outcome,
});

/** One finished week, duel, league week, season or goal, stored once and never changed. */
export const ChallengeResult = z.object({
  challenge_id: ChallengeID,
  kind: z.enum(["week", "duel", "league_week", "season", "goal", "miles", "miles_goal"]),
  exercise_id: z.string().nullable(),
  from: LocalDate,
  to: LocalDate,
  /** The reader's outcome; for a goal, won means reached. */
  outcome: Outcome,
  trophies: z.array(TrophyKind),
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
export type Challenge = z.infer<typeof Challenge>;
export type ResultMember = z.infer<typeof ResultMember>;
export type ChallengeResult = z.infer<typeof ChallengeResult>;
export type Challenges = z.infer<typeof Challenges>;
