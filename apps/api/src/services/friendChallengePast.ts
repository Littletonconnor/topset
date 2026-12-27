// What a finished challenge reads as: each stored result
// with every member's score, newest first for a year, and how each member is
// named: friends by name, members of a group who aren't friends by
// first name and initial, and anyone in a broken-up pair as a former friend.
import type { ChallengeResult } from "@topset/schema/challengeResults.ts";
import type { AthleteID } from "@topset/schema/ids.ts";
import { trophiesOf } from "@topset/training/challengeTrophies.ts";
import { addDays } from "@topset/training/weeks.ts";
import type { Caller } from "./caller.ts";
import type { ChallengeRow, ChallengeWorld, ResultRow } from "./friendChallengeLoad.ts";
import type { Lifter } from "./friendFigures.ts";
import { isTimed } from "./friendBestGames.ts";
import { isGame } from "./friendGames.ts";

const PAST_DAYS = 365;
const FORMER_FRIEND = "A former friend";

const RIVAL_KINDS: ReadonlySet<string> = new Set([
  "week",
  "duel",
  "miles",
  "both",
  "minutes",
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

/** Whether a kind starts with one yes: against a friend or several, a game, or a week together. */
export const rivalKind = (challenge: Pick<ChallengeRow, "kind">) => RIVAL_KINDS.has(challenge.kind);

/** Whether a challenge is between just two lifters. */
export const betweenTwo = (challenge: Pick<ChallengeRow, "kind" | "several">) =>
  rivalKind(challenge) && !challenge.several;

/** "Sam Kim" reads "Sam K." to members of a group who are not friends. */
const shortName = (name: string) => {
  const [first, second] = name.trim().split(/\s+/u);
  return second === undefined ? (first ?? name) : `${first} ${second.slice(0, 1)}.`;
};

export interface View {
  readonly caller: Caller;
  readonly world: ChallengeWorld;
  readonly friends: ReadonlySet<AthleteID>;
  readonly lifters: ReadonlyMap<AthleteID, Lifter>;
  readonly today: string;
  readonly now: Date;
}

export function nameOf(view: View, challenge: { pair: boolean }, id: AthleteID): string {
  const name = view.world.people.get(id)?.name;
  if (id === view.caller.athleteId || (view.friends.has(id) && name !== undefined)) {
    return name ?? "";
  }
  return challenge.pair || name === undefined ? FORMER_FRIEND : shortName(name);
}

/** A miles goal ranks no one: you first, then by name. */
const byMeThenName =
  (view: View) =>
  (a: ResultRow, b: ResultRow): number => {
    const me = view.caller.athleteId;
    if (a.athleteId === me || b.athleteId === me) {
      return a.athleteId === me ? -1 : 1;
    }
    const name = (r: ResultRow) => view.world.people.get(r.athleteId)?.name ?? "";
    return name(a).localeCompare(name(b));
  };

/** What a result is decided on: a duel's gain, or the score. */
function rankOf(r: ResultRow): number {
  if (isTimed(r.kind)) {
    // Fewest seconds first, and whoever never had a go last.
    return r.score === 0 ? -Infinity : -r.score;
  }
  return r.kind === "duel" ? (r.gainPct ?? 0) : r.score;
}

/** Winners first in a game, where the score alone may not say who won. */
const byResult = (a: ResultRow, b: ResultRow) =>
  (isGame(a.kind) ? Number(b.outcome === "won") - Number(a.outcome === "won") : 0) || rankOf(b) - rankOf(a);

/** What the challenge was set up as, for its result to say. */
function setUpOf(challenge: ChallengeRow | undefined) {
  if (challenge === undefined) {
    return { several: false, playing_for: null, goal_m: null, target: null, load_lb: null, card: null };
  }
  const { several, playingFor, goalM, target, loadLb, card } = challenge;
  return { several, playing_for: playingFor, goal_m: goalM, target, load_lb: loadLb, card };
}

export function pastOf(view: View, results: readonly ResultRow[]): ChallengeResult[] {
  const since = addDays(view.today, -PAST_DAYS);
  const byId = new Map(view.world.challenges.map((c) => [c.id, c]));
  const isPair = (id: ChallengeRow["id"]) => {
    const challenge = byId.get(id);
    return challenge === undefined || betweenTwo(challenge);
  };
  return results
    .filter((r) => r.athleteId === view.caller.athleteId && r.toDate >= since)
    .toSorted((a, b) => b.toDate.localeCompare(a.toDate) || a.kind.localeCompare(b.kind))
    .map((mine) =>
      Object.assign(setUpOf(byId.get(mine.challengeId)), {
        challenge_id: mine.challengeId,
        kind: mine.kind,
        exercise_id: mine.exerciseId,
        from: mine.fromDate,
        to: mine.toDate,
        outcome: mine.outcome,
        trophies: trophiesOf(mine),
        members: results
          .filter((r) => r.challengeId === mine.challengeId && r.kind === mine.kind && r.fromDate === mine.fromDate)
          .toSorted(mine.kind === "miles_goal" ? byMeThenName(view) : byResult)
          .map((r) => ({
            athlete_id: r.athleteId,
            display_name: nameOf(view, { pair: isPair(r.challengeId) }, r.athleteId),
            me: r.athleteId === view.caller.athleteId,
            score: r.score,
            gain_pct: r.gainPct,
            metres: r.metres,
            trained: r.trained,
            planned: r.planned,
            days: r.days,
            sets: r.sets,
            planned_sets: r.plannedSets,
            side: r.side,
            head_start_m: r.headStartM,
            squares: r.squares,
            line: r.line,
            leg_m: r.legM,
            letters: r.letters,
            outcome: r.outcome,
          })),
      }),
    );
}
