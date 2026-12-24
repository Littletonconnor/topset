// What a friend's workouts come to by day: which were lifting, how far their
// runs and walks went, how long their cardio took, and the working sets in the rest.
import { setsDone } from "@topset/training/adherence.ts";
import { isCardio } from "@topset/training/cardio.ts";
import type { RunDay } from "@topset/training/milesScore.ts";
import { isRun, isWalk } from "@topset/training/runRecords.ts";
import type { LoggedSession } from "./history.ts";

export const isOuting = (exerciseId: string): boolean => isRun(exerciseId) || isWalk(exerciseId);

/** The day and distance of each exercise `counts` picks: its working sets. */
export function runsOf(logged: readonly LoggedSession[], counts: (exerciseId: string) => boolean): RunDay[] {
  return logged.flatMap((session) =>
    session.exercises
      .filter((entry) => counts(entry.exercise_id))
      .map((entry) => ({
        local_date: session.local_date,
        metres: entry.sets.reduce((sum, set) => sum + (set.type === "warmup" ? 0 : (set.distance_m ?? 0)), 0),
      }))
      .filter((run) => run.metres > 0),
  );
}

export interface CardioDay {
  readonly local_date: string;
  readonly seconds: number;
}

/** The day and time of each cardio exercise's working sets, whatever its kind. */
export function cardioTimeOf(logged: readonly LoggedSession[]): CardioDay[] {
  return logged.flatMap((session) =>
    session.exercises
      .filter((entry) => isCardio(entry.exercise_id))
      .map((entry) => ({
        local_date: session.local_date,
        seconds: entry.sets.reduce((sum, set) => sum + (set.type === "warmup" ? 0 : (set.duration_s ?? 0)), 0),
      }))
      .filter((outing) => outing.seconds > 0),
  );
}

/** Working sets finished on each day, cardio left out. */
export function setsByDay(logged: readonly LoggedSession[]): Map<string, number> {
  const days = new Map<string, number>();
  for (const session of logged) {
    const sets = session.exercises
      .filter((entry) => !isCardio(entry.exercise_id))
      .reduce((sum, entry) => sum + setsDone(entry.sets), 0);
    days.set(session.local_date, (days.get(session.local_date) ?? 0) + sets);
  }
  return days;
}

/** Which workouts had lifting, which were cardio alone, and how far each run or walk went, by id. */
export function sortWorkouts(own: readonly LoggedSession[]) {
  const lifting = own.filter((session) => session.exercises.some((entry) => !isCardio(entry.exercise_id)));
  const cardio = own.filter((session) => !lifting.includes(session));
  const onFoot = cardio.filter((session) => session.exercises.every((entry) => isOuting(entry.exercise_id)));
  return {
    lifting,
    cardioOnly: new Set<string>(cardio.map((session) => session.id)),
    outings: new Map<string, number>(
      onFoot.map((session) => [session.id, runsOf([session], isOuting).reduce((sum, run) => sum + run.metres, 0)]),
    ),
  };
}
