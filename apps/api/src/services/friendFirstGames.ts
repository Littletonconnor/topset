// The two challenges won by getting there first: so many push-ups, and so many
// miles walked and run.
import { firstToRank, towards } from "@topset/training/firstTo.ts";
import type { Step } from "@topset/training/firstTo.ts";
import { each, ranked, zoneOf } from "./friendGameTable.ts";
import type { Game, GameSide, GameTable, Playing } from "./friendGameTable.ts";
import { localDate } from "./periods.ts";

interface Race {
  readonly target: number;
  readonly steps: (playing: Playing) => readonly Step[];
  readonly side: (total: number) => GameSide;
}

function firstTo(table: GameTable, { target, steps, side }: Race): Game {
  const { people, world } = table;
  const standings = people.map((playing) => towards(target, steps(playing)));
  const [first] = people
    .flatMap(({ member }, i) => {
      const at = standings[i]?.reached_at ?? null;
      return at === null ? [] : [{ id: member.athleteId, at }];
    })
    .toSorted((a, b) => a.at.localeCompare(b.at));
  return {
    now: { first: first ?? null },
    sides: each(people, (_, i) => side(standings[i]?.total ?? 0)),
    outcomes: ranked(table, standings.map(firstToRank)),
    endedOn: first === undefined ? null : localDate(new Date(first.at), zoneOf(world, first.id)),
  };
}

export function playPushUps(table: GameTable): Game {
  const { world, challenge } = table;
  const added = world.plays.filter((p) => p.challengeId === challenge.id && p.kind === "add");
  return firstTo(table, {
    target: challenge.target ?? Infinity,
    steps: ({ member }) =>
      added
        .filter((p) => p.athleteId === member.athleteId)
        .map((p) => ({ at: p.playedAt.toISOString(), amount: p.amount ?? 0 })),
    side: (total) => ({ score: total }),
  });
}

export function playFirstMiles(table: GameTable): Game {
  return firstTo(table, {
    target: table.challenge.goalM ?? Infinity,
    steps: ({ efforts }) => efforts.map((effort) => ({ at: effort.at, amount: effort.metres })),
    side: (total) => ({ score: Math.round(total), metres: total }),
  });
}
