// Challenges between friends (RFC 0030, part 6): a week, a lift duel, a
// weekly league and a goal together, their results, past challenges, the
// trophy case and the record between two lifters. Scores are the server's;
// the phone shows them. Nothing here reaches MCP.
import { z } from "zod";
import { AthleteID, ChallengeID } from "./ids.ts";
import { LocalDate } from "./primitives.ts";
import { Outcome, TrophyCount, TrophyKind } from "./challengeParts.ts";
import { LiftLevelName } from "./friends.ts";

export const ChallengeKind = z.enum(["week", "duel", "league", "goal"]);

/** A new challenge. The phone makes the id, so sending it again changes nothing. */
export const ChallengeSpec = z.object({
  id: ChallengeID,
  kind: ChallengeKind,
  /** One friend for a week or duel; 2 to 11 for a league or goal. */
  friend_ids: z.array(AthleteID).min(1).max(11),
  /** The duel's lift; null otherwise. */
  exercise_id: z.string().nullable(),
  /** A duel runs 4 or 8 weeks; other kinds ignore it. */
  weeks: z.union([z.literal(4), z.literal(8)]).nullable(),
  /** Now, with each plan cut to the days left, or the next Monday (the 1st for a goal). */
  starts: z.enum(["now", "monday"]),
  /** The challenge this is a rematch of. */
  rematch_of: ChallengeID.nullable(),
});

export const ChallengeMember = z.object({
  athlete_id: AthleteID,
  display_name: z.string(),
  me: z.boolean(),
  state: z.enum(["invited", "joined", "left"]),
  /** Points so far (week, league), or pace so far (duel); null for a goal or before it starts. */
  score: z.number().nullable(),
  /** A duel's gain above the start, in percent to a tenth. */
  gain_pct: z.number().nullable(),
  /** A duel's level at the start. */
  level: LiftLevelName.nullable(),
  /** Days trained and planned so far, for a goal's sum. */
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
  members: z.array(ChallengeMember),
});

export const ResultMember = z.object({
  athlete_id: AthleteID,
  /** "A former friend" once removed, blocked or gone. */
  display_name: z.string(),
  me: z.boolean(),
  score: z.number(),
  gain_pct: z.number().nullable(),
  outcome: Outcome,
});

/** One finished week, duel, league week, season or goal, stored once and never changed. */
export const ChallengeResult = z.object({
  challenge_id: ChallengeID,
  kind: z.enum(["week", "duel", "league_week", "season", "goal"]),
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
