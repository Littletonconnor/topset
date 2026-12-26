// Friends' workouts as the Friends tab, a friend's page and a program run
// together list them, each filtered by what that friend shares.
import type { FriendLift, FriendWorkout } from "@topset/schema/friends.ts";
import { topSetOf } from "./friendFigures.ts";
import type { WorkoutHead } from "./friendFigures.ts";
import { showsLoad } from "./friendLifts.ts";
import type { Person } from "./friendStrength.ts";

/** What one workout trained, as this person shares it: no lifts while Strength is off, no sets while Weights is. */
export function liftsDone({ lifter, shares }: Person, head: WorkoutHead): FriendLift[] {
  // This session's own lifts: a walk on the day of a workout shows only the walk.
  const done = shares.strength || head.outingMetres !== null ? lifter.lifts.get(head.id) : undefined;
  return (done ?? []).map((lift) => ({
    exercise_id: lift.exercise_id,
    top_set: shares.weights && showsLoad(lift.exercise_id) ? topSetOf(lift.top_set) : null,
    new_best: lift.prs.some((hit) => hit.kind === "e1rm"),
  }));
}

interface Workouts {
  /** Whose workouts to show. */
  readonly people: readonly Person[];
  readonly limit: number;
}

/**
 * Their latest workouts, newest first. The app has no switch for them: one says when they trained,
 * so it goes with Days, and its lifts go with Strength.
 */
export function workoutsOf({ people, limit }: Workouts): FriendWorkout[] {
  const heads = people
    .filter((person) => person.shares.workouts && person.shares.days)
    .flatMap((person) => person.lifter.recent.map((head) => ({ person, head })))
    .toSorted((a, b) => b.head.localDate.localeCompare(a.head.localDate))
    .slice(0, limit);
  return heads.map(({ person, head }) => ({
    session_id: head.id,
    athlete_id: person.lifter.id,
    display_name: person.lifter.athlete.display_name,
    name: head.name,
    local_date: head.localDate,
    minutes: head.minutes,
    metres: head.outingMetres,
    lifts: liftsDone(person, head),
    cheered_by: [],
    cheered: false,
  }));
}
