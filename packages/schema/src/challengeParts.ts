// The parts of a challenge's result that a friend's page also reads: the
// outcome, the trophy kinds and the record between two lifters.
// Kept apart from challenges.ts so friends.ts can import them.
import { z } from "zod";

export const Outcome = z.enum(["won", "lost", "tied"]);
export const TrophyKind = z.enum([
  "week_won",
  "duel_won",
  "league_week",
  "season_champion",
  "goal_reached",
  "rematch_won",
  "miles_won",
  "miles_goal_reached",
  "miles_race_won",
  "plan_kept",
  "week_together",
  "cardio_won",
  "ball_won",
  "bingo_won",
  "sun_kept",
  "relay_finished",
  "match_won",
  "push_ups_won",
  "most_reps_won",
  "deck_won",
  "hang_won",
  "fastest_mile_won",
  "first_miles_won",
  "plan_won",
  "bests_won",
]);

export const TrophyCount = z.object({ kind: TrophyKind, count: z.number().int().min(1) });

/** Wins, losses and ties in the challenges one of two lifters wins, between just the two. */
export const HeadToHead = z.object({ won: z.number().int(), lost: z.number().int(), tied: z.number().int() });

export type Outcome = z.infer<typeof Outcome>;
export type TrophyKind = z.infer<typeof TrophyKind>;
export type TrophyCount = z.infer<typeof TrophyCount>;
export type HeadToHead = z.infer<typeof HeadToHead>;
