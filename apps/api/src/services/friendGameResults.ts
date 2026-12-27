// A finished game's rows, one for each person in it: what they did and whether
// they won. One that ends early is due half a day after the day it ended.
import { isDue } from "./friendChallengeDates.ts";
import type { Period } from "./friendChallengeDates.ts";
import type { AthleteID } from "@topset/schema/ids.ts";
import type { ChallengeRow, ChallengeWorld } from "./friendChallengeLoad.ts";
import { lostTheFirst } from "./friendRematches.ts";
import type { Game, GameSide } from "./friendGameTable.ts";
import type { challengeResults } from "../db/challengeResults.ts";
import type { writeMeta } from "./rows.ts";

type NewResult = typeof challengeResults.$inferInsert;

interface Ending {
  readonly world: ChallengeWorld;
  readonly challenge: ChallengeRow;
  readonly period: Period;
  readonly now: Date;
  readonly meta: ReturnType<typeof writeMeta>;
}

/** The rows, or none while it is still going or with fewer than two people in it. */
export function gameResults(ending: Ending, game: Game): NewResult[] {
  const { world } = ending;
  const period = { ...ending.period, to: game.endedOn ?? ending.period.to };
  const zones = [...game.sides.keys()].map((id) => world.people.get(id)?.tz ?? "UTC");
  if (game.sides.size < 2 || !isDue(period, zones, ending.now)) {
    return [];
  }
  return [...game.sides].map(([athleteId, side]) => rowOf(ending, { period, game, athleteId, side }));
}

interface Finished {
  readonly period: Period;
  readonly game: Game;
  readonly athleteId: AthleteID;
  readonly side: GameSide;
}

const NOTHING_KEPT = {
  metres: null,
  trained: null,
  planned: null,
  squares: null,
  line: null,
  leg_m: null,
  letters: null,
} satisfies Omit<GameSide, "score">;

function rowOf({ world, challenge, meta }: Ending, { period, game, athleteId, side }: Finished): NewResult {
  const kept = { ...NOTHING_KEPT, ...side };
  return {
    ...meta,
    athleteId,
    challengeId: challenge.id,
    kind: period.kind,
    fromDate: period.from,
    toDate: period.to,
    exerciseId: challenge.exerciseId,
    score: side.score ?? 0,
    metres: kept.metres,
    trained: kept.trained,
    planned: kept.planned,
    squares: kept.squares,
    line: kept.line,
    legM: kept.leg_m,
    letters: kept.letters,
    outcome: game.outcomes.get(athleteId) ?? "lost",
    rematch: challenge.rematchOf !== null && lostTheFirst(world, challenge, athleteId),
  };
}
