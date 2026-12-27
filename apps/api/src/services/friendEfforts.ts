// A lifter's finished workouts as the games between friends read them, and
// their best at each bodyweight move Match me can call.
import { setsDone } from "@topset/training/adherence.ts";
import { isCardio } from "@topset/training/cardio.ts";
import type { Exposure } from "@topset/training/exposures.ts";
import type { Effort } from "@topset/training/gameEfforts.ts";
import { MATCH_MOVES, isMatchMove } from "@topset/training/matchMe.ts";
import type { MatchMove } from "@topset/training/matchMe.ts";
import { isOuting } from "./friendOutings.ts";
import type { WorkoutHead } from "./friendFigures.ts";
import type { LoggedSession } from "./history.ts";
import { localHour } from "./periods.ts";

type Entry = LoggedSession["exercises"][number];

const total = (entries: readonly Entry[], of: (set: Entry["sets"][number]) => number) =>
  entries.reduce(
    (sum, entry) => sum + entry.sets.reduce((each, set) => each + (set.type === "warmup" ? 0 : of(set)), 0),
    0,
  );

type Head = Pick<WorkoutHead, "startedAt" | "endedAt">;

/** When a session finished, and the hour it started where the lifter was; a day alone has no hour. */
function timesOf(session: LoggedSession, head: Head | undefined, tz: string): Pick<Effort, "at" | "hour"> {
  const startedAt = head?.startedAt ?? null;
  const finishedAt = head?.endedAt ?? startedAt;
  return {
    at: finishedAt?.toISOString() ?? `${session.local_date}T00:00:00.000Z`,
    hour: startedAt === null ? null : localHour(startedAt, tz),
  };
}

/** What each of a lifter's sessions came to, oldest first. */
export function effortsOf(
  own: readonly LoggedSession[],
  read: {
    readonly heads: ReadonlyMap<string, Head>;
    readonly lifts: ReadonlyMap<string, readonly Exposure[]>;
    readonly tz: string;
  },
): Effort[] {
  const done = new Set<string>();
  return own.map((session) => {
    const lifting = session.exercises.filter((entry) => !isCardio(entry.exercise_id));
    const cardio = session.exercises.filter((entry) => isCardio(entry.exercise_id));
    // The first workouts Topset has are all new, so they tick nothing.
    const isNew = done.size > 0 && lifting.some((entry) => !done.has(entry.exercise_id));
    for (const entry of lifting) {
      done.add(entry.exercise_id);
    }
    return {
      ...timesOf(session, read.heads.get(session.id), read.tz),
      local_date: session.local_date,
      lifted: lifting.length > 0,
      sets: lifting.reduce((sum, entry) => sum + setsDone(entry.sets), 0),
      cardio_s: total(cardio, (set) => set.duration_s ?? 0),
      metres: total(
        cardio.filter((entry) => isOuting(entry.exercise_id)),
        (set) => set.distance_m ?? 0,
      ),
      new_best: (read.lifts.get(session.id) ?? []).some((lift) => lift.prs.some((hit) => hit.kind === "e1rm")),
      new_exercise: isNew,
    };
  });
}

/** The most reps, or the longest hold, of each move they have logged with no weight added. */
export function bestsOf(own: readonly LoggedSession[]): Map<MatchMove, number> {
  const bests = new Map<MatchMove, number>();
  for (const { exercise_id: id, sets } of own.flatMap((session) => session.exercises)) {
    if (!isMatchMove(id)) {
      continue;
    }
    for (const set of sets.filter((each) => (each.load_lb ?? 0) === 0)) {
      const amount = Math.round((MATCH_MOVES[id].timed ? set.duration_s : set.reps) ?? 0);
      if (amount > (bests.get(id) ?? 0)) {
        bests.set(id, amount);
      }
    }
  }
  return bests;
}

/** Reads the most reps of an exercise in a set with no weight added, warm-ups left out, from a day on; null when there is none. */
export const unloadedRepsOf =
  (own: readonly LoggedSession[]) =>
  (exerciseId: string, from: string): number | null => {
    const reps = own
      .filter((session) => session.local_date >= from)
      .flatMap((session) => session.exercises.filter((entry) => entry.exercise_id === exerciseId))
      .flatMap((entry) => entry.sets)
      .flatMap((set) => (set.type !== "warmup" && (set.load_lb ?? 0) === 0 && set.reps !== null ? [set.reps] : []));
    const most = Math.max(0, ...reps);
    return most === 0 ? null : most;
  };
