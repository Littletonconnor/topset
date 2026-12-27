// What a finished challenge leaves behind: one result per week, duel, season,
// goal or game, with what each member did, stored once and never changed.
import { z } from "zod";
import { BingoSquare, gameResult } from "./challengeGames.ts";
import { Outcome, TrophyKind } from "./challengeParts.ts";
import { AthleteID, ChallengeID } from "./ids.ts";
import { Lb, LocalDate } from "./primitives.ts";

export const ResultMember = z.object({
  athlete_id: AthleteID,
  /** "A former friend" once removed, blocked or gone. */
  display_name: z.string(),
  me: z.boolean(),
  /** As a running challenge's score: whole minutes for cardio minutes; 0 for someone who never had a go. */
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
  side: z.number().int().min(0).max(1).nullable().default(null),
  head_start_m: z.number().nullable().default(null),
  ...gameResult,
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
  ]),
  exercise_id: z.string().nullable(),
  from: LocalDate,
  to: LocalDate,
  /** The reader's outcome; for a goal, the sun or a relay, won means everyone did it. */
  outcome: Outcome,
  trophies: z.array(TrophyKind),
  /** Started with more than one friend: everyone level at the top won it. */
  several: z.boolean().default(false),
  playing_for: z.string().nullable().default(null),
  /** What it was to: a distance in metres, push-ups or cards, and the weight most reps were done at. */
  goal_m: z.number().nullable().default(null),
  target: z.number().int().nullable().default(null),
  load_lb: Lb.nullable().default(null),
  /** Bingo's card. */
  card: z.array(BingoSquare).nullable().default(null),
  members: z.array(ResultMember),
});

export type ResultMember = z.infer<typeof ResultMember>;
export type ChallengeResult = z.infer<typeof ChallengeResult>;
