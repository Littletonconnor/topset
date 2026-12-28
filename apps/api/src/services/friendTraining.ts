// What a lifter's workouts come to for their friends: lifts with their bests,
// training days, runs and cardio. Worked out once for the workouts it came from
// and kept with them (friendSessions.ts), because the math over six months of
// sets costs as much as reading them.
import type { LiftHistory } from "@topset/training/exposures.ts";
import { isRun } from "@topset/training/runRecords.ts";
import type { Lifter } from "./friendFigures.ts";
import { bestsOf, unloadedRepsOf } from "./friendEfforts.ts";
import { cardioTimeOf, isOuting, runsOf, setsByDay, sortWorkouts } from "./friendOutings.ts";
import { historyOf, liftsBySession } from "./history.ts";
import type { FriendSession, LoggedSession } from "./history.ts";

type Figures = Pick<
  Lifter,
  "lifts" | "days" | "liftDays" | "liftSets" | "moved" | "runs" | "cardio" | "bests" | "unloadedReps"
>;

export interface FriendTraining extends Figures {
  readonly history: LiftHistory;
  readonly own: readonly LoggedSession[];
  readonly outings: ReadonlyMap<string, number>;
  readonly cardioOnly: ReadonlySet<string>;
}

/** Which of a lifter's workouts count: the days, both included, and whether imported ones do. */
export interface Counted {
  readonly from: string;
  readonly to: string;
  readonly appOnly: boolean;
}

/** Everything the friends' pages read from these workouts. */
export function trainingFrom(own: readonly LoggedSession[]): FriendTraining {
  const { lifting, outings, cardioOnly } = sortWorkouts(own);
  const history = historyOf(own);
  return {
    own,
    history,
    lifts: liftsBySession(own, history),
    days: [...new Set(own.map((session) => session.local_date))],
    liftDays: [...new Set(lifting.map((session) => session.local_date))],
    liftSets: setsByDay(lifting),
    moved: runsOf(own, isOuting),
    runs: runsOf(own, isRun),
    cardio: cardioTimeOf(own),
    bests: () => bestsOf(own),
    unloadedReps: unloadedRepsOf(own),
    outings,
    cardioOnly,
  };
}

export const countedIn = (all: readonly FriendSession[], { from, to, appOnly }: Counted): FriendSession[] =>
  all.filter(({ local_date: date, imported }) => date >= from && date <= to && !(appOnly && imported));

/** By the list of workouts it came from, so it is dropped with them. */
const workedOut = new WeakMap<readonly FriendSession[], Map<string, FriendTraining>>();

/** The training in a lifter's kept workouts that count, worked out the first time it is asked for. */
export function trainingOf(kept: readonly FriendSession[], counted: Counted): FriendTraining {
  const known = workedOut.get(kept) ?? new Map<string, FriendTraining>();
  workedOut.set(kept, known);
  const key = `${counted.from}:${counted.to}:${counted.appOnly}`;
  const found = known.get(key);
  if (found !== undefined) {
    return found;
  }
  const made = trainingFrom(countedIn(kept, counted));
  known.set(key, made);
  return made;
}
