// The Friends tab's strength boards (RFC 0030, part 3): each lift the reader
// and a friend both train, with levels and gains, never weights. Only lifters
// who share their strength are on a board.
import type { FriendSharing, StrengthBoard } from "@topset/schema/friends.ts";
import type { Lifter } from "./friendFigures.ts";
import { gainOf, levelOf, liftsLogged } from "./friendFigures.ts";

/** One lifter as the Friends tab shows them, and what they share. */
export interface Person {
  readonly lifter: Lifter;
  readonly me: boolean;
  readonly shares: FriendSharing;
  readonly since: Date | null;
}

/** A board for each lift someone other than the reader has logged. */
export function strengthOf(people: readonly Person[]): StrengthBoard[] {
  const sharing = people.filter((person) => person.shares.strength);
  const lifts = [...new Set(sharing.flatMap((person) => liftsLogged(person.lifter)))];
  const order = ["elite", "advanced", "intermediate", "novice", "beginner"];
  return lifts
    .map((exerciseId) => ({
      exercise_id: exerciseId,
      rows: sharing
        .filter((person) => liftsLogged(person.lifter).includes(exerciseId))
        .map((person) => ({
          athlete_id: person.lifter.id,
          display_name: person.lifter.athlete.display_name,
          me: person.me,
          level: levelOf(person.lifter, exerciseId),
          gain_pct: gainOf(person.lifter, exerciseId),
        }))
        .toSorted(
          (a, b) =>
            order.indexOf(a.level ?? "") - order.indexOf(b.level ?? "") || (b.gain_pct ?? 0) - (a.gain_pct ?? 0),
        ),
    }))
    .filter((board) => board.rows.some((row) => !row.me));
}
