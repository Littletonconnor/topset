// The record between two lifters, from the challenges one of them won.
import type { MemberResult, ResultKind } from "./challengeScore.ts";

/** The kinds one of two lifters wins. */
const PAIR_RACES: ReadonlySet<ResultKind> = new Set([
  "week",
  "duel",
  "miles",
  "minutes",
  "ball",
  "bingo",
  "match",
  "push_ups",
  "most_reps",
  "deck",
  "hang",
  "fastest_mile",
  "first_miles",
]);

export interface HeadToHead {
  readonly won: number;
  readonly lost: number;
  readonly tied: number;
}

/** The record between two lifters, from the caller's outcomes in every kind one of them wins, between just the two. */
export function headToHead(results: readonly Pick<MemberResult, "kind" | "outcome">[]): HeadToHead {
  const counted = results.filter((r) => PAIR_RACES.has(r.kind));
  return {
    won: counted.filter((r) => r.outcome === "won").length,
    lost: counted.filter((r) => r.outcome === "lost").length,
    tied: counted.filter((r) => r.outcome === "tied").length,
  };
}
