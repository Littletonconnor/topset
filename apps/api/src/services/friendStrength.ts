// The Friends tab's strength boards: each lift a friend
// trains, with levels and gains, in pounds only from friends who share weights. Only lifters
// who share their strength are on a board.
import type { FriendSharing, StrengthBoard, StrengthRow } from "@topset/schema/friends.ts";
import { LEVEL_LIFTS } from "@topset/training/liftLevel.ts";
import type { Lifter } from "./friendFigures.ts";
import { gainLbOf, gainOf, levelOf, liftsLogged } from "./friendFigures.ts";
import { liftsToCompare, showsLoad } from "./friendLifts.ts";

/** One lifter as the Friends tab shows them, and what they share. */
export interface Person {
  readonly lifter: Lifter;
  readonly me: boolean;
  readonly shares: FriendSharing;
  readonly since: Date | null;
  /** They opened a link the reader sent. */
  readonly joinedYou: boolean;
  readonly saidYes: boolean;
}

/** Everyone's level and gain on one lift. */
const rowsOf = (people: readonly Person[], exerciseId: string): StrengthRow[] =>
  people.map((person) => ({
    athlete_id: person.lifter.id,
    display_name: person.lifter.athlete.display_name,
    me: person.me,
    level: levelOf(person.lifter, exerciseId),
    gain_pct: gainOf(person.lifter, exerciseId),
    gain_lb: (person.me || person.shares.weights) && showsLoad(exerciseId) ? gainLbOf(person.lifter, exerciseId) : null,
  }));

/** Each lift with the people on it, for the lifts someone other than the reader trains. */
function boards(people: readonly Person[], liftsOf: (lifter: Lifter) => readonly string[]): StrengthBoard[] {
  const byLift = new Map<string, Person[]>();
  for (const person of people.filter((each) => each.shares.strength)) {
    for (const lift of liftsOf(person.lifter)) {
      byLift.set(lift, [...(byLift.get(lift) ?? []), person]);
    }
  }
  return [...byLift]
    .filter(([, on]) => on.some((person) => !person.me))
    .map(([lift, on]) => ({ exercise_id: lift, rows: rowsOf(on, lift) }));
}

const LEVEL_ORDER = ["elite", "advanced", "intermediate", "novice", "beginner"];
const byLevel = (a: StrengthRow, b: StrengthRow): number =>
  LEVEL_ORDER.indexOf(a.level ?? "") - LEVEL_ORDER.indexOf(b.level ?? "") || (b.gain_pct ?? 0) - (a.gain_pct ?? 0);

/** A board for each lift with levels, the highest level first. */
export const strengthOf = (people: readonly Person[]): StrengthBoard[] =>
  boards(people, liftsLogged).map(({ exercise_id, rows }) => ({ exercise_id, rows: rows.toSorted(byLevel) }));

/** The same for every other weighted lift: gains alone, for the people who have one. */
export function gainsOf(people: readonly Person[]): StrengthBoard[] {
  const levels = new Set<string>(LEVEL_LIFTS);
  return boards(people, (lifter) => liftsToCompare(lifter).filter((id) => !levels.has(id)))
    .map(({ exercise_id, rows }) => ({ exercise_id, rows: rows.filter((row) => row.gain_pct !== null) }))
    .filter((board) => board.rows.some((row) => !row.me));
}
