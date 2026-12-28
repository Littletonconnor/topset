// Challenges between friends: a week, a lift duel, a
// weekly miles duel, a week of cardio minutes and the games in challengeGames.ts. Their results are in challengeResults.ts. Scores are the server's;
// the phone shows them. Nothing here reaches MCP.
import { z } from "zod";
import { AthleteID, ChallengeID } from "./ids.ts";
import { Lb, LocalDate } from "./primitives.ts";
import { BallNow, BingoSquare, FirstThere, MatchNow, PlayingCard, SunNow, gameMember } from "./challengeGames.ts";
import { TrophyCount } from "./challengeParts.ts";
import { ChallengeResult } from "./challengeResults.ts";
import { LiftLevelName } from "./friends.ts";

export const ChallengeKind = z.enum([
  "week",
  "duel",
  "miles",
  "minutes",
  "ball",
  "bingo",
  "sun",
  "relay",
  "match",
  "push_ups",
  "most_reps",
  "deck",
  "hang",
  "fastest_mile",
  "first_miles",
]);

/** What a challenge is played for, in a few words between friends: "Coffee". */
export const PlayingFor = z.string().trim().min(1).max(30);

/** A new challenge. The phone makes the id, so sending it again changes nothing. */
export const ChallengeSpec = z.object({
  id: ChallengeID,
  kind: ChallengeKind,
  /** 1 to 9 friends. The list takes more, so an older app is told why. */
  friend_ids: z.array(AthleteID).min(1).max(29),
  /** The lift of a duel or of most reps; null otherwise. */
  exercise_id: z.string().nullable(),
  /** A duel runs 4 or 8 weeks unless it has dates; other kinds ignore it. */
  weeks: z.union([z.literal(4), z.literal(8)]).nullable(),
  /**
   * This week, counting everything since Monday; now, with each plan cut to
   * the days left; the next Monday; or on `dates` the
   * lifter picked. A day gone by before everyone answered moves to the day they had.
   */
  starts: z.enum(["this_week", "now", "monday", "dates"]),
  /** The first and last day, for a week, duel, miles duel, cardio minutes or a game that starts on dates; null otherwise. */
  starts_on: LocalDate.nullable().default(null),
  ends_on: LocalDate.nullable().default(null),
  /** The challenge this is a rematch of. */
  rematch_of: ChallengeID.nullable(),
  /** The distance in metres of first to a distance, which needs it. Other kinds ignore it. */
  goal_m: z.number().positive().max(10_000_000).nullable().default(null),
  /** A miles duel scored as a percent of each runner's usual week. Other kinds ignore it. */
  even: z.boolean().default(false),
  /** A miles duel where each runner starts ahead by how much less they usually cover. Other kinds ignore it. */
  head_start: z.boolean().default(false),
  /** Push-ups to get to, or the cards in the deck: 13, 26 or 52. Other kinds ignore it. */
  target: z.number().int().min(1).max(1000).nullable().default(null),
  /** The weight most reps are done at. Other kinds ignore it. */
  load_lb: Lb.nullable().default(null),
  playing_for: PlayingFor.nullable().default(null),
});

export const ChallengeMember = z.object({
  athlete_id: AthleteID,
  display_name: z.string(),
  me: z.boolean(),
  state: z.enum(["invited", "joined", "left"]),
  /** Points so far (week), pace (duel), metres or percent (miles duel), whole minutes of cardio (minutes), push-ups or reps, seconds of their longest hang or fastest mile or deck; null before it starts or before their first go. */
  score: z.number().nullable(),
  /** Metres run so far in a miles duel; null for other kinds. */
  metres: z.number().nullable().default(null),
  /** A duel's gain above the start, in percent to a tenth. */
  gain_pct: z.number().nullable(),
  /** A duel's level at the start. */
  level: LiftLevelName.nullable(),
  /** Days of plan trained and planned so far, for a week; null for other kinds. */
  trained: z.number().int().nullable(),
  planned: z.number().int().nullable(),
  /** Working sets done, never past the plan, and planned, for a week between two; null otherwise and before races counted sets. */
  sets: z.number().int().nullable().default(null),
  planned_sets: z.number().int().nullable().default(null),
  /** The days trained so far in a week; null for other kinds. */
  days: z.array(LocalDate).nullable().default(null),
  /** A duel's gain at the end of each week so far, the running week last, in percent; null for other kinds. */
  gain_weeks: z.array(z.number()).nullable().default(null),
  /** A duel's usual gain over its whole length at this member's level, in percent: a pace of 1×. */
  usual_pct: z.number().nullable().default(null),
  /** The side of the rope, 0 or 1, in a week with several friends; null otherwise. */
  side: z.number().int().min(0).max(1).nullable().default(null),
  /** Metres a miles duel with a head start began them with; null otherwise. */
  head_start_m: z.number().nullable().default(null),
  ...gameMember,
});

export const Challenge = z.object({
  id: ChallengeID,
  kind: ChallengeKind,
  exercise_id: z.string().nullable(),
  starts_on: LocalDate,
  ends_on: LocalDate,
  /** The day a challenge still waiting begins with whoever is in, if someone hasn't answered by then; null once it has begun. */
  answer_by: LocalDate.nullable().default(null),
  /** Invited: waiting for someone to answer. Running: started or starting on starts_on. */
  state: z.enum(["invited", "running"]),
  invited_by: AthleteID,
  /** The reader can still pause it: once each, for illness or injury. */
  can_pause: z.boolean(),
  /** The distance in metres of first to a distance. */
  goal_m: z.number().nullable().default(null),
  /** Push-ups to get to, or the cards in the deck. */
  target: z.number().int().nullable().default(null),
  /** The weight most reps are done at. */
  load_lb: Lb.nullable().default(null),
  /** A miles duel scored as a percent of each runner's usual week. */
  even: z.boolean().default(false),
  /** A miles duel where each runner starts ahead by how much less they usually cover. */
  head_start: z.boolean().default(false),
  playing_for: z.string().nullable().default(null),
  /** A week, duel, miles duel, cardio minutes or a game started with more than one friend: it begins once everyone has answered or the invite runs out, and each member leaves on their own. */
  several: z.boolean().default(false),
  members: z.array(ChallengeMember),
  /** Where a game stands; each null for every other kind and before it starts. */
  ball: BallNow.nullable().default(null),
  card: z.array(BingoSquare).nullable().default(null),
  sun: SunNow.nullable().default(null),
  match: MatchNow.nullable().default(null),
  first: FirstThere.nullable().default(null),
  deck: z.array(PlayingCard).nullable().default(null),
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
export type Challenges = z.infer<typeof Challenges>;
