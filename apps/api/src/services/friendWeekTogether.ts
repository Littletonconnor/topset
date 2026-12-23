// The week the reader and their friends share: the plates on one bar, one for
// each planned workout done, and how far each has walked and run since Monday.
// Someone who doesn't share their days is on neither.
import type { WeekTogether } from "@topset/schema/friends.ts";
import { metresIn } from "@topset/training/milesScore.ts";
import { addDays, weekStart } from "@topset/training/weeks.ts";
import type { WorkoutHead } from "./friendFigures.ts";
import type { Person } from "./friendStrength.ts";

const startOf = (head: WorkoutHead): string => head.startedAt?.toISOString() ?? `${head.localDate}T12:00:00.000Z`;

/** This week's first lifting workout of each day, oldest first, up to the lifter's own plan. */
function workoutsDone({ lifter }: Person): WorkoutHead[] {
  const monday = weekStart(lifter.today);
  const byDay = new Map<string, WorkoutHead>();
  // Recent is newest first, so the last one written for a day is its first.
  for (const head of lifter.recent.filter((each) => each.outingMetres === null && each.localDate >= monday)) {
    byDay.set(head.localDate, head);
  }
  const done = [...byDay.values()].toSorted((a, b) => startOf(a).localeCompare(startOf(b)));
  return done.slice(0, lifter.planned ?? done.length);
}

function setBest({ lifter, shares }: Person, day: string): boolean {
  const ids = new Set(lifter.recent.filter((head) => head.localDate === day).map((head) => String(head.id)));
  return (
    shares.workouts &&
    [...lifter.prs.entries()].some(([key, kinds]) => kinds.includes("e1rm") && ids.has(key.split(":")[0] ?? ""))
  );
}

export function weekTogether(people: readonly Person[]): WeekTogether {
  const sharing = people.filter((person) => person.shares.days);
  const done = sharing.map((person) => ({ person, workouts: workoutsDone(person) }));
  const plates = done
    .flatMap(({ person, workouts }) => workouts.map((head) => ({ person, head })))
    .toSorted((a, b) => startOf(a.head).localeCompare(startOf(b.head)));
  const me = people.find((person) => person.me);
  return {
    from: me === undefined ? null : weekStart(me.lifter.today),
    planned: done.reduce((sum, { person, workouts }) => sum + (person.lifter.planned ?? workouts.length), 0),
    plates: plates.map(({ person, head }) => ({
      athlete_id: person.lifter.id,
      local_date: head.localDate,
      new_best: setBest(person, head.localDate),
    })),
    distances: sharing
      .map(({ lifter }) => {
        const monday = weekStart(lifter.today);
        return {
          athlete_id: lifter.id,
          metres: Math.round(metresIn(lifter.moved, { from: monday, to: addDays(monday, 6) })),
        };
      })
      .filter(({ metres }) => metres > 0)
      .toSorted((a, b) => b.metres - a.metres),
  };
}
