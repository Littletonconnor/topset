// Where a game between friends stands, for its screen and for its result: the
// ball, the bingo card, the sun, the relay, Match me, the first to a number and
// the best single go, each worked out from what its people logged and the plays they made. A game reads the same loaded
// world as every other challenge, so it costs no extra queries.
import type { AthleteID } from "@topset/schema/ids.ts";
import { bingoRank, bingoStanding } from "@topset/training/bingo.ts";
import type { GameKind } from "@topset/training/challengeScore.ts";
import { ballNow, canThrow, catchers } from "@topset/training/passBall.ts";
import type { ChallengeRow, ChallengeWorld } from "./friendChallengeLoad.ts";
import type { Lifter } from "./friendFigures.ts";
import { each, ranked } from "./friendGameTable.ts";
import type { Game, GameTable, Playing } from "./friendGameTable.ts";
import { playDeck, playFastestMile, playHang, playMostReps } from "./friendBestGames.ts";
import { playFirstMiles, playPushUps } from "./friendFirstGames.ts";
import { playMatch } from "./friendMatch.ts";
import { byJoining } from "./friendSides.ts";
import { playRelay, playSun } from "./friendTogetherGames.ts";

const GAMES: ReadonlySet<string> = new Set<GameKind>([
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
]);
export const isGame = (kind: string): kind is GameKind => GAMES.has(kind);

function playBall(table: GameTable): Game {
  const { people, challenge, world } = table;
  const ids = people.map(({ member }) => member.athleteId);
  const throws = world.plays.flatMap((p) =>
    p.challengeId === challenge.id && p.kind === "throw" && p.toId !== null
      ? [{ by: p.athleteId, to: p.toId, at: p.playedAt.toISOString() }]
      : [],
  );
  const ball = ballNow(ids, throws, `${challenge.startsOn}T00:00:00.000Z`);
  const holder = people.find(({ member }) => member.athleteId === ball?.holder);
  if (ball === null || holder === undefined) {
    return { now: {}, sides: new Map(), outcomes: new Map(), endedOn: null };
  }
  const isHolder = ({ member }: Playing) => member.athleteId === ball.holder;
  return {
    now: {
      ball: {
        holder_id: holder.member.athleteId,
        from_id: ids.find((id) => id === ball.from) ?? null,
        since: ball.since,
        can_throw: canThrow(ball, holder.efforts),
        to_ids: ids.filter((id) => catchers(ball, ids).includes(id)),
      },
    },
    sides: each(people, (playing) => ({ score: isHolder(playing) ? 0 : 1 })),
    outcomes: each(people, (playing) => (isHolder(playing) ? "lost" : "won")),
    endedOn: null,
  };
}

function playBingo(table: GameTable): Game {
  const { people, challenge } = table;
  const card = challenge.card ?? [];
  const standings = people.map(({ efforts }) => bingoStanding(card, efforts));
  return {
    now: { card },
    sides: each(people, (_, i) => {
      const { squares = [], line = null } = standings[i] ?? {};
      return { score: squares.length, squares: [...squares], line: line === null ? null : [...line] };
    }),
    outcomes: ranked(table, standings.map(bingoRank)),
    endedOn: null,
  };
}

const PLAY: Readonly<Record<GameKind, (table: GameTable) => Game>> = {
  ball: playBall,
  bingo: playBingo,
  sun: playSun,
  relay: playRelay,
  match: playMatch,
  push_ups: playPushUps,
  most_reps: playMostReps,
  deck: playDeck,
  hang: playHang,
  fastest_mile: playFastestMile,
  first_miles: playFirstMiles,
};

/** Where a game stands now; null for the kinds that aren't games. */
export function gameOf(
  context: { world: ChallengeWorld; lifters: ReadonlyMap<AthleteID, Lifter>; now: Date },
  challenge: ChallengeRow,
): Game | null {
  if (!isGame(challenge.kind)) {
    return null;
  }
  const { world, lifters, now } = context;
  const people = byJoining(world, challenge).flatMap((member) => {
    const lifter = lifters.get(member.athleteId);
    if (lifter === undefined || member.state !== "joined") {
      return [];
    }
    const efforts = lifter
      .efforts()
      .filter((e) => e.local_date >= challenge.startsOn && e.local_date <= challenge.endsOn);
    return [{ member, lifter, efforts }];
  });
  const game = PLAY[challenge.kind]({ world, challenge, now, people });
  // Someone who can still join could keep it going, unless it is already won.
  const isOpen =
    (game.now.first ?? null) === null &&
    challenge.invitedUntil > now &&
    world.members.some((m) => m.challengeId === challenge.id && m.state === "invited");
  return isOpen ? { ...game, endedOn: null } : game;
}
