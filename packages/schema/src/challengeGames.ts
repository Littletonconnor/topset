// The challenges with rules of their own: who holds the ball, a bingo card,
// how high the sun is, who has the baton and whose call it is, and the plays a
// lifter makes in them. The server works every one out from what people log.
import { z } from "zod";
import { AthleteID } from "./ids.ts";
import { Instant, LocalDate } from "./primitives.ts";

/** Whoever holds the ball at the end loses. */
export const BallNow = z.object({
  holder_id: AthleteID,
  /** Who threw it to them; null for the one it started with. */
  from_id: AthleteID.nullable(),
  since: Instant,
  /** The holder has trained since, so they can throw it on. */
  can_throw: z.boolean(),
  /** Whom the holder can throw it to. */
  to_ids: z.array(AthleteID),
});

/** What ticks a square off; each is read from what a lifter logs. */
export const BingoSquare = z.enum([
  "workout",
  "cardio_30",
  "new_best",
  "two_miles",
  "two_in_three",
  "before_9",
  "new_exercise",
  "weekend",
  "back_to_back",
  "cardio_twice",
  "sets_15",
  "three_workouts",
  "after_6",
]);

export const SunNow = z.object({
  /** From 0 at the hills to 1 at the top of the sky. */
  height: z.number(),
  /** Where it will be once tonight has passed. */
  by_morning: z.number(),
  /** How much one more workout lifts it. */
  lift: z.number(),
  /** The day it went down; null while it is up. */
  set_on: LocalDate.nullable(),
});

/** The bodyweight sets a call can be: reps, or seconds for a hold. */
export const MatchMove = z.enum(["push-up", "bodyweight-squat", "plank", "wall-sit"]);

export const MatchNow = z.object({
  /** Counts up with each call; an answer names the round it is for. */
  round: z.number().int().min(1),
  /** Whose call it is, or was. */
  caller_id: AthleteID,
  /** The set called and what the caller did; null while the call is waited for. */
  move: MatchMove.nullable(),
  amount: z.number().int().nullable(),
  /** When the call or the answers are due; null once it is over. */
  due_at: Instant.nullable(),
});

/** Who got to the target first, and when. */
export const FirstThere = z.object({ id: AthleteID, at: Instant });

/** A card in the deck: its suit says what to do and its reps how many. */
export const PlayingCard = z.object({
  suit: z.enum(["hearts", "spades", "diamonds", "clubs"]),
  /** 1 for an ace, 11 to 13 for a jack, queen and king. */
  rank: z.number().int().min(1).max(13),
  /** The number on it, 10 for a face card and 11 for an ace. */
  reps: z.number().int().min(2).max(11),
});

const bingoSquares = z.array(z.number().int().min(0).max(8)).nullable().default(null);

/** What a game shows about each person; null for every other kind and before it starts. */
export const gameMember = {
  /** Bingo's squares ticked, 0 to 8 from the top left, and the first three in a row. */
  squares: bingoSquares,
  line: bingoSquares,
  /** A relay's leg in metres, and whether they carry the baton now; metres is how much of it they have done. */
  leg_m: z.number().nullable().default(null),
  baton: z.boolean().default(false),
  /** Letters taken in Match me, 0 to 4, what the call comes to for them, and their answer. */
  letters: z.number().int().min(0).max(4).nullable().default(null),
  target: z.number().int().nullable().default(null),
  answer: z.enum(["match", "letter"]).nullable().default(null),
  /** The best they have done of each move, so a call can show what it asks of them. */
  bests: z
    .array(z.object({ move: MatchMove, best: z.number().int() }))
    .nullable()
    .default(null),
};

/** What a finished game keeps about each person. */
export const gameResult = {
  squares: bingoSquares,
  line: bingoSquares,
  leg_m: z.number().nullable().default(null),
  letters: z.number().int().min(0).max(4).nullable().default(null),
};

/** Throws the ball on, once the lifter has trained. */
export const BallThrow = z.object({ kind: z.literal("throw"), to: AthleteID });

/** Calls a set the lifter has just done. */
export const MatchCall = z.object({
  kind: z.literal("call"),
  round: z.number().int().min(1),
  move: MatchMove,
  /** Reps, or seconds for a hold. */
  amount: z.number().int().min(1).max(3600),
});

/** The lifter has done their share of the call. */
export const MatchDone = z.object({ kind: z.literal("match"), round: z.number().int().min(1) });

/** The lifter takes the letter instead. */
export const LetterTaken = z.object({ kind: z.literal("letter"), round: z.number().int().min(1) });

/** When a lifter finished a go, by their phone: it tells their goes apart, so one sent twice counts once. */
const goAt = Instant;

/** Push-ups just done, toward the target. */
export const PushUpsDone = z.object({ kind: z.literal("add"), reps: z.number().int().min(1).max(500), at: goAt });

/** A hang just timed. */
export const HangDone = z.object({ kind: z.literal("hang"), seconds: z.number().int().min(1).max(3600), at: goAt });

/** The whole deck, just timed. */
export const DeckDone = z.object({ kind: z.literal("deck"), seconds: z.number().int().min(1).max(86_400), at: goAt });

/** Takes back the lifter's own push-ups, hang or deck from that moment. */
export const TakeBack = z.object({ kind: z.literal("undo"), at: goAt });

/** One play in a game. Sending the same one again changes nothing. */
export const ChallengePlay = z.discriminatedUnion("kind", [
  BallThrow,
  MatchCall,
  MatchDone,
  LetterTaken,
  PushUpsDone,
  HangDone,
  DeckDone,
  TakeBack,
]);

export type BingoSquare = z.infer<typeof BingoSquare>;
export type MatchMove = z.infer<typeof MatchMove>;
export type BallNow = z.infer<typeof BallNow>;
export type SunNow = z.infer<typeof SunNow>;
export type MatchNow = z.infer<typeof MatchNow>;
export type FirstThere = z.infer<typeof FirstThere>;
export type PlayingCard = z.infer<typeof PlayingCard>;
export type ChallengePlay = z.infer<typeof ChallengePlay>;
