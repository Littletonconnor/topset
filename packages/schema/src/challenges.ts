// Challenges between friends: a week, a lift duel, a
// weekly league, a goal together, a weekly miles duel, a monthly miles goal, a 4-week miles race, a week of
// cardio minutes and the games in challengeGames.ts. Their results are in challengeResults.ts. Scores are the server's;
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
  "league",
  "goal",
  "miles",
  "miles_goal",
  "miles_race",
  "both",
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
  /** 1 to 9 friends for a week, duel, miles duel, cardio minutes or a game; one for a week together; 2 to 11 for a league or goal; 1 to 29 for a miles goal or miles race. */
  friend_ids: z.array(AthleteID).min(1).max(29),
  /** The lift of a duel or of most reps; null otherwise. */
  exercise_id: z.string().nullable(),
  /** A duel runs 4 or 8 weeks unless it has dates; other kinds ignore it. */
  weeks: z.union([z.literal(4), z.literal(8)]).nullable(),
  /**
   * This week, counting everything since Monday; now, with each plan cut to
   * the days left; the next Monday (the 1st for a goal); or on `dates` the
   * lifter picked. A day gone by before everyone answered moves to the day they had.
   */
  starts: z.enum(["this_week", "now", "monday", "dates"]),
  /** The first and last day, for a week, duel, miles duel, cardio minutes or a game that starts on dates; null otherwise. */
  starts_on: LocalDate.nullable().default(null),
  ends_on: LocalDate.nullable().default(null),
  /** The challenge this is a rematch of. */
  rematch_of: ChallengeID.nullable(),
  /** The distance in metres of a miles goal, where null suggests last month's plus 5%, and of first to a distance, which needs it. Other kinds ignore it. */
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
  /** Points so far (week, league), pace (duel), metres or percent (miles duel), metres this week (miles race), whole minutes of cardio (minutes), push-ups or reps, seconds of their longest hang or fastest mile or deck; null for a goal, before it starts or before their first go. */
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
  /** The side of the rope, 0 or 1, in a week with several friends; null otherwise. */
  side: z.number().int().min(0).max(1).nullable().default(null),
  /** Metres a miles duel with a head start began them with; null otherwise. */
  head_start_m: z.number().nullable().default(null),
  ...gameMember,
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
  /** The day a challenge still waiting begins with whoever is in, if someone hasn't answered by then; null once it has begun, and for a league or goal. */
  answer_by: LocalDate.nullable().default(null),
  /** Invited: waiting for someone to answer. Running: started or starting on starts_on. */
  state: z.enum(["invited", "running"]),
  invited_by: AthleteID,
  /** The reader can still pause it: once each, for illness or injury. */
  can_pause: z.boolean(),
  /** The distance in metres of a miles goal or of first to a distance. */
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
  /** A league's or miles race's last finished week, once one has finished; null otherwise. */
  last_week: LastWeek.nullable().default(null),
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
export type WeekPlace = z.infer<typeof WeekPlace>;
export type LastWeek = z.infer<typeof LastWeek>;
export type Challenge = z.infer<typeof Challenge>;
export type Challenges = z.infer<typeof Challenges>;
