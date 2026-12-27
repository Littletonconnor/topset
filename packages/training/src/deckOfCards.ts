// Deck of cards: each card is a set, its suit the move and its number the reps.
// Everyone turns over the same cards in the same order, and the fastest through wins.
import { dealt } from "./dealt.ts";

export type Suit = "hearts" | "spades" | "diamonds" | "clubs";

export interface PlayingCard {
  readonly suit: Suit;
  /** 1 for an ace, 11 to 13 for a jack, queen and king. */
  readonly rank: number;
  readonly reps: number;
}

/** A quarter, half or whole deck. */
export const DECK_SIZES: readonly number[] = [13, 26, 52];

const ACE_REPS = 11;
const FACE_REPS = 10;
const SUITS: readonly Suit[] = ["hearts", "spades", "diamonds", "clubs"];
const RANKS = Array.from({ length: 13 }, (_, i) => i + 1);

const repsOf = (rank: number) => (rank === 1 ? ACE_REPS : Math.min(rank, FACE_REPS));

/** Every suit has a share of a cut deck, so nobody draws all push-ups. */
export function deckFor(challengeId: string, size: number): PlayingCard[] {
  const each = Math.floor(size / SUITS.length);
  const bySuit = SUITS.map((suit) =>
    dealt(RANKS, `${challengeId}:${suit}`, RANKS.length).map((rank) => ({ suit, rank, reps: repsOf(rank) })),
  );
  const cut = bySuit.flatMap((cards) => cards.slice(0, each));
  const extra = dealt(
    bySuit.flatMap((cards) => cards.slice(each, each + 1)),
    `${challengeId}:extra`,
    size - cut.length,
  );
  return dealt([...cut, ...extra], challengeId, size);
}
