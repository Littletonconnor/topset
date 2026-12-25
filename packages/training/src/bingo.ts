// Bingo: a 3 by 3 card, the same for everyone, that ticks itself off from
// what each person logs. A workout is always in the middle, so every card
// opens with something each of them was going to do anyway. The first to three
// in a row wins, and with no row by the end, the most squares.
import { counts } from "./gameEfforts.ts";
import type { Effort } from "./gameEfforts.ts";
import { addDays, daysBetween } from "./weeks.ts";

const MINUTE = 60;
const TWO_MILES_M = 2 * 1609.344;
const MANY_SETS = 15;
const MORNING_HOUR = 9;
const EVENING_HOUR = 18;

export type BingoSquare =
  | "workout"
  | "cardio_30"
  | "new_best"
  | "two_miles"
  | "two_in_three"
  | "before_9"
  | "new_exercise"
  | "weekend"
  | "back_to_back"
  | "cardio_twice"
  | "sets_15"
  | "three_workouts"
  | "after_6";

/** Everything but the middle one. */
const POOL: readonly BingoSquare[] = [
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
];

const LINES: readonly (readonly [number, number, number])[] = [
  [0, 1, 2],
  [3, 4, 5],
  [6, 7, 8],
  [0, 3, 6],
  [1, 4, 7],
  [2, 5, 8],
  [0, 4, 8],
  [2, 4, 6],
];

/** A number from a string, and the next one from a number: the same card for the same challenge every time. */
const seedOf = (text: string) =>
  text
    .split("")
    .reduce((hash, letter) => Math.imul(hash ^ (letter.codePointAt(0) ?? 0), 16_777_619) >>> 0, 2_166_136_261);
const nextOf = (seed: number) => (Math.imul(seed, 1_664_525) + 1_013_904_223) >>> 0;

/** The card for a challenge, from its id. */
export function bingoCard(challengeId: string): BingoSquare[] {
  const left = [...POOL];
  const card: BingoSquare[] = [];
  let seed = seedOf(challengeId);
  while (card.length < 8) {
    seed = nextOf(seed);
    // The high bits: the low ones of this generator repeat.
    card.push(...left.splice((seed >>> 8) % left.length, 1));
  }
  return [...card.slice(0, 4), "workout", ...card.slice(4)];
}

/** Squares that take more than one workout. */
type Joint = "two_in_three" | "back_to_back" | "cardio_twice" | "three_workouts";

const isJoint = (square: BingoSquare): square is Joint =>
  ["two_in_three", "back_to_back", "cardio_twice", "three_workouts"].includes(square);

/** Whether one workout alone ticks a square. */
function onItsOwn(square: Exclude<BingoSquare, Joint>, effort: Effort): boolean {
  switch (square) {
    case "workout": {
      return effort.lifted;
    }
    case "cardio_30": {
      return effort.cardio_s >= 30 * MINUTE;
    }
    case "new_best": {
      return effort.new_best;
    }
    case "two_miles": {
      return effort.metres >= TWO_MILES_M;
    }
    case "before_9": {
      return effort.hour !== null && effort.hour < MORNING_HOUR && counts(effort);
    }
    case "after_6": {
      return effort.hour !== null && effort.hour >= EVENING_HOUR && counts(effort);
    }
    case "new_exercise": {
      return effort.new_exercise;
    }
    case "weekend": {
      // 2026-01-05 was a Monday.
      return counts(effort) && ((daysBetween("2026-01-05", effort.local_date) % 7) + 7) % 7 >= 5;
    }
    case "sets_15": {
      return effort.sets >= MANY_SETS;
    }
  }
}

/** Whether a workout ticks a square that takes several, given the days that counted before it. */
function withOthers(square: Joint, effort: Effort, before: readonly Effort[]): boolean {
  const lifted = new Set(before.filter((e) => e.lifted && e.local_date < effort.local_date).map((e) => e.local_date));
  switch (square) {
    case "two_in_three": {
      return effort.lifted && [...lifted].some((day) => day >= addDays(effort.local_date, -2));
    }
    case "three_workouts": {
      return effort.lifted && lifted.size >= 2;
    }
    case "back_to_back": {
      return counts(effort) && before.some((e) => counts(e) && e.local_date === addDays(effort.local_date, -1));
    }
    case "cardio_twice": {
      return effort.cardio_s > 0 && before.some((e) => e.cardio_s > 0 && e.local_date < effort.local_date);
    }
  }
}

export interface BingoStanding {
  /** The squares ticked, 0 to 8, left to right from the top. */
  readonly squares: readonly number[];
  /** The three in a row that came first; null without one. */
  readonly line: readonly number[] | null;
  /** When that row was finished, as an ISO instant. */
  readonly line_at: string | null;
}

/** One person's card, from their workouts on the challenge's days. */
export function bingoStanding(card: readonly BingoSquare[], efforts: readonly Effort[]): BingoStanding {
  const inOrder = efforts.toSorted((a, b) => a.at.localeCompare(b.at));
  const ticked = card.map(
    (square) =>
      inOrder.find((effort, i) =>
        isJoint(square) ? withOthers(square, effort, inOrder.slice(0, i)) : onItsOwn(square, effort),
      )?.at ?? null,
  );
  const rows = LINES.flatMap((line) => {
    const times = line.map((i) => ticked[i] ?? null).filter((at) => at !== null);
    return times.length === 3 ? [{ line, at: times.toSorted().at(-1) ?? "" }] : [];
  });
  const first = rows.toSorted((a, b) => a.at.localeCompare(b.at))[0];
  return {
    squares: ticked.flatMap((at, i) => (at === null ? [] : [i])),
    line: first?.line ?? null,
    line_at: first?.at ?? null,
  };
}

/** What places are decided on: a row beats any number of squares, and an earlier row beats a later one. */
export const bingoRank = (standing: BingoStanding): number =>
  standing.line_at === null ? standing.squares.length : 1e15 - Date.parse(standing.line_at);
