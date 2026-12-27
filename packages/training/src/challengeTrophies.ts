// The trophies a finished challenge earns each member. The server runs it; the
// phone shows the result.
import type { MemberResult, ResultKind } from "./challengeScore.ts";

type LiftTrophy =
  | "week_won"
  | "duel_won"
  | "league_week"
  | "season_champion"
  | "goal_reached"
  | "rematch_won"
  | "plan_kept"
  | "week_together";
type GameTrophy =
  | "ball_won"
  | "bingo_won"
  | "sun_kept"
  | "relay_finished"
  | "match_won"
  | "push_ups_won"
  | "most_reps_won"
  | "deck_won"
  | "hang_won"
  | "fastest_mile_won"
  | "first_miles_won";
/** Won only by the challenges that start themselves. */
type AutomaticOnly = "plan_won" | "bests_won";
export type TrophyKind =
  | LiftTrophy
  | GameTrophy
  | AutomaticOnly
  | "miles_won"
  | "miles_goal_reached"
  | "miles_race_won"
  | "cardio_won";

/** What each result kind earns; a miles race's weeks earn nothing, only the race does. */
const TROPHY: Readonly<Record<ResultKind, TrophyKind | null>> = {
  week: "week_won",
  duel: "duel_won",
  league_week: "league_week",
  season: "season_champion",
  goal: "goal_reached",
  both: "week_together",
  miles: "miles_won",
  miles_goal: "miles_goal_reached",
  miles_week: null,
  miles_race: "miles_race_won",
  minutes: "cardio_won",
  ball: "ball_won",
  bingo: "bingo_won",
  sun: "sun_kept",
  relay: "relay_finished",
  match: "match_won",
  push_ups: "push_ups_won",
  most_reps: "most_reps_won",
  deck: "deck_won",
  hang: "hang_won",
  fastest_mile: "fastest_mile_won",
  first_miles: "first_miles_won",
};

/** Every planned day of a week or a league week trained, win or lose; days past the plan add nothing. */
export function planKept(result: MemberResult): boolean {
  const { trained, planned } = result;
  const weekly = result.kind === "week" || result.kind === "league_week" || result.kind === "both";
  return weekly && typeof trained === "number" && typeof planned === "number" && planned > 0 && trained >= planned;
}

/**
 * The trophies one member's result earns, Plan kept first. A tie earns no win,
 * except equal points at a league's top.
 */
export function trophiesOf(result: MemberResult): TrophyKind[] {
  const kept: TrophyKind[] = planKept(result) ? ["plan_kept"] : [];
  const earned = result.outcome === "won" || (result.kind === "league_week" && result.outcome === "tied");
  const trophy = TROPHY[result.kind];
  if (!earned || trophy === null) {
    return kept;
  }
  return result.rematch && !TOGETHER.has(result.kind) ? [...kept, trophy, "rematch_won"] : [...kept, trophy];
}

/** Earned beside a win, or for one week of a longer challenge: never a challenge won by itself. */
const BESIDE_A_WIN: ReadonlySet<TrophyKind> = new Set(["plan_kept", "rematch_won", "league_week"]);

/** The one trophy a won challenge leaves on the leaderboard; null for a result that didn't win one. */
export const challengeTrophy = (result: MemberResult): TrophyKind | null =>
  trophiesOf(result).find((kind) => !BESIDE_A_WIN.has(kind)) ?? null;

/** The kinds won or lost together, where a rematch beats nobody. */
const TOGETHER: ReadonlySet<ResultKind> = new Set(["both", "sun", "relay"]);

export type AutomaticKind = "plan" | "miles" | "minutes" | "fastest_mile" | "new_bests";

/** What a month of each challenge that starts itself gives: the cup its hand-sent challenge gives, where it has one. */
export const AUTOMATIC_TROPHY: Readonly<Record<AutomaticKind, TrophyKind>> = {
  plan: "plan_won",
  miles: "miles_won",
  minutes: "cardio_won",
  fastest_mile: "fastest_mile_won",
  new_bests: "bests_won",
};
