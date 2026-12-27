// Match me: whose call it is, what the call comes to for each person, and who
// still owes an answer. Someone who left stays in the rounds they played.
import { LETTERS, MATCH_MOVES, isMatchMove, matchNow, matchTarget } from "@topset/training/matchMe.ts";
import type { MatchMove, MatchState, Play } from "@topset/training/matchMe.ts";
import { addDays } from "@topset/training/weeks.ts";
import type { PlayRow } from "./friendChallengeLoad.ts";
import { each, ranked } from "./friendGameTable.ts";
import type { Game, GameTable, Playing } from "./friendGameTable.ts";
import { byJoining } from "./friendSides.ts";

const MOVES = Object.keys(MATCH_MOVES).filter(isMatchMove);

/**
 * Someone's best at each move: what they have logged or done in this game
 * before `until`, or a usual one to start from.
 */
export function matchBests(
  { lifter, member }: Playing,
  plays: readonly PlayRow[],
  until: string,
): Map<MatchMove, number> {
  const logged = lifter.bests();
  return new Map(
    MOVES.map((move) => {
      const here = plays.filter(
        (p) => p.athleteId === member.athleteId && p.move === move && p.playedAt.toISOString() < until,
      );
      const best = Math.max(logged.get(move) ?? 0, ...here.map((p) => p.amount ?? 0));
      return [move, best > 0 ? best : MATCH_MOVES[move].usual];
    }),
  );
}

const isTurn = (kind: PlayRow["kind"]): kind is Play["kind"] =>
  kind === "call" || kind === "match" || kind === "letter";

const playsIn = ({ world, challenge }: GameTable): PlayRow[] =>
  world.plays
    .filter((p) => p.challengeId === challenge.id && isTurn(p.kind))
    .toSorted((a, b) => a.playedAt.getTime() - b.playedAt.getTime());

const asPlays = (rows: readonly PlayRow[]): Play[] =>
  rows.flatMap(({ athleteId, kind, playedAt }) =>
    isTurn(kind) ? [{ by: athleteId, kind, at: playedAt.toISOString() }] : [],
  );

/** From the first day, or from the second person's yes when that came later: nobody can call to an empty gym. */
function startOf({ world, challenge }: GameTable): string {
  const from = `${challenge.startsOn}T00:00:00.000Z`;
  const second = byJoining(world, challenge)[1]?.joinedAt?.toISOString() ?? from;
  return second > from ? second : from;
}

/** Whose call it is; the starter's once the caller has left. */
const callerIn = ({ challenge, people }: GameTable, { caller }: MatchState) =>
  people.find(({ member }) => member.athleteId === caller)?.member.athleteId ?? challenge.athleteId;

/** What the call comes to for someone; null for the caller, and for anyone out of it or not in it yet. */
function targetOf(
  playing: Playing,
  called: { row: PlayRow | undefined; letters: number; best: number },
): number | null {
  const { row, letters, best } = called;
  if (!row?.move || row.athleteId === playing.member.athleteId || letters >= LETTERS) {
    return null;
  }
  const joinedAt = playing.member.joinedAt ?? row.playedAt;
  return joinedAt > row.playedAt ? null : matchTarget(row.move, row.share ?? 1, best);
}

/** Every round played through, up to now or to the end. */
function played(table: GameTable, rows: readonly PlayRow[]): MatchState {
  const { world, challenge } = table;
  const from = startOf(table);
  const ended = `${addDays(challenge.endsOn, 1)}T12:00:00.000Z`;
  const now = table.now.toISOString();
  const players = byJoining(world, challenge).map((m) => ({
    id: m.athleteId,
    joined_at: m.athleteId === challenge.athleteId ? from : (m.joinedAt?.toISOString() ?? from),
    // Leaving is the last thing that changes a member's row.
    left_at: m.state === "left" ? m.updatedAt.toISOString() : null,
  }));
  return matchNow(players, asPlays(rows), { from, now: now < ended ? now : ended });
}

export function playMatch(table: GameTable): Game {
  const { people } = table;
  const rows = playsIn(table);
  const state = played(table, rows);
  const { call } = state;
  const row = rows.find((p) => p.athleteId === call?.by && p.playedAt.toISOString() === call.at);
  const [move, amount] = [row?.move ?? null, row?.amount ?? null];
  const until = call?.at ?? table.now.toISOString();
  const lettersOf = (id: string) => Math.min(LETTERS, state.letters.get(id) ?? 0);
  const sides = each(people, (playing) => {
    const id = playing.member.athleteId;
    const letters = lettersOf(id);
    const bests = matchBests(playing, rows, until);
    const best = (move === null ? null : bests.get(move)) ?? 1;
    return {
      score: LETTERS - letters,
      letters,
      target: targetOf(playing, { row, letters, best }),
      answer: state.answers.get(id) ?? null,
      bests: [...bests].map(([of, most]) => ({ move: of, best: most })),
    };
  });
  return {
    now: { match: { round: state.round, caller_id: callerIn(table, state), move, amount, due_at: state.due_at } },
    sides,
    outcomes: ranked(
      table,
      people.map(({ member }) => LETTERS - lettersOf(member.athleteId)),
    ),
    endedOn: state.over_at?.slice(0, 10) ?? null,
  };
}
