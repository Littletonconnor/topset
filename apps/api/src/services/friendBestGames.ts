// The challenges your best single go counts in, however many you have: reps at
// a weight, a hang, a deck of cards and a mile. The first two are won by the
// most, the last two by the fewest seconds.
import type { GameKind } from "@topset/training/challengeScore.ts";
import { deckFor } from "@topset/training/deckOfCards.ts";
import { fastestMile } from "@topset/training/fastestMile.ts";
import { mostReps } from "@topset/training/mostReps.ts";
import { each, ranked } from "./friendGameTable.ts";
import type { Game, GameTable, Playing } from "./friendGameTable.ts";

const TIMED: ReadonlySet<string> = new Set<GameKind>(["deck", "fastest_mile"]);
/** Whether the fewest seconds win. */
export const isTimed = (kind: string): boolean => TIMED.has(kind);

/** Where everyone stands on their best go; someone who hasn't had one is behind everyone who has. */
function bestOf(table: GameTable, best: (playing: Playing) => number | null): Game {
  const bests = table.people.map((playing) => best(playing));
  const rank = (score: number) => (isTimed(table.challenge.kind) ? 1 / score : score);
  return {
    now: {},
    sides: each(table.people, (_, i) => ({ score: bests[i] ?? null })),
    outcomes: ranked(
      table,
      bests.map((score) => (score === null ? 0 : rank(score))),
    ),
    endedOn: null,
  };
}

/** The seconds of every go someone has timed. */
function timesOf({ world, challenge }: GameTable, { member }: Playing): number[] {
  return world.plays.flatMap((p) =>
    p.challengeId === challenge.id &&
    p.athleteId === member.athleteId &&
    (p.kind === "hang" || p.kind === "deck") &&
    p.amount !== null
      ? [p.amount]
      : [],
  );
}

export const playHang = (table: GameTable): Game =>
  bestOf(table, (playing) => {
    const times = timesOf(table, playing);
    return times.length === 0 ? null : Math.max(...times);
  });

export function playDeck(table: GameTable): Game {
  const { id, target } = table.challenge;
  const game = bestOf(table, (playing) => {
    const times = timesOf(table, playing);
    return times.length === 0 ? null : Math.min(...times);
  });
  return { ...game, now: { deck: deckFor(id, target ?? 0) } };
}

export function playMostReps(table: GameTable): Game {
  const { exerciseId, loadLb, startsOn, endsOn } = table.challenge;
  return bestOf(table, ({ lifter }) => {
    const days = lifter.history.get(exerciseId ?? "") ?? [];
    const during = days.filter((day) => day.local_date >= startsOn && day.local_date <= endsOn);
    return mostReps(during, loadLb ?? 0);
  });
}

export function playFastestMile(table: GameTable): Game {
  const { world, challenge } = table;
  return bestOf(table, ({ member }) => {
    const runs = world.runs.get(member.athleteId) ?? [];
    return fastestMile(
      runs.filter((run) => run.local_date >= challenge.startsOn && run.local_date <= challenge.endsOn),
    );
  });
}
