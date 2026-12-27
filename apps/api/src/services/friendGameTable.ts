// What every game between friends is given and gives back: the people at the
// table with their workouts, and where each of them stands.
import type { Challenge, ChallengeMember } from "@topset/schema/challenges.ts";
import type { AthleteID } from "@topset/schema/ids.ts";
import { groupOutcomes, outcomes } from "@topset/training/challengeScore.ts";
import type { Outcome } from "@topset/training/challengeScore.ts";
import type { Effort } from "@topset/training/gameEfforts.ts";
import type { ChallengeRow, ChallengeWorld, MemberRow } from "./friendChallengeLoad.ts";
import type { Lifter } from "./friendFigures.ts";

/** What a game says about one person. */
export type GameSide = Partial<
  Pick<
    ChallengeMember,
    | "metres"
    | "trained"
    | "planned"
    | "squares"
    | "line"
    | "leg_m"
    | "baton"
    | "letters"
    | "target"
    | "answer"
    | "bests"
  >
> & { /** Null before their first go. */ readonly score: number | null };

export interface Game {
  /** Where it stands as a whole. */
  readonly now: Partial<Pick<Challenge, "ball" | "card" | "sun" | "match" | "first" | "deck">>;
  readonly sides: ReadonlyMap<AthleteID, GameSide>;
  /** Everyone's outcome were it to end now. */
  readonly outcomes: ReadonlyMap<AthleteID, Outcome>;
  /** The day it ended before its last: the sun went down, the baton reached the flag, someone got there first, or one was left in. */
  readonly endedOn: string | null;
}

export interface Playing {
  readonly member: MemberRow;
  readonly lifter: Lifter;
  /** Their workouts on the challenge's days. */
  readonly efforts: readonly Effort[];
}

export interface GameTable {
  readonly world: ChallengeWorld;
  readonly challenge: ChallengeRow;
  readonly now: Date;
  /** Everyone still in it, in the order they joined. */
  readonly people: readonly Playing[];
}

/** Where someone lives, for the day something they did fell on. */
export const zoneOf = (world: Pick<ChallengeWorld, "people">, id: AthleteID): string =>
  world.people.get(id)?.tz ?? "UTC";

/** Something about each person, by id. */
export const each = <T>(people: readonly Playing[], of: (playing: Playing, index: number) => T) =>
  new Map(people.map((playing, i) => [playing.member.athleteId, of(playing, i)]));

/** The highest wins, everyone level at the top together when there are several. */
export function ranked({ people, challenge }: GameTable, scores: readonly number[]): Map<AthleteID, Outcome> {
  const decided = challenge.several ? groupOutcomes(scores) : outcomes(scores);
  return each(people, (_, i) => decided[i] ?? "lost");
}
