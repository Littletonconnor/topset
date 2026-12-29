// Friends on one lift, for a friend's page of it, opened from Friends.
// The dates are days trained, so a friend shows only while they share both
// days and strength; their weights only while they share those too.
import type { FriendLiftHistory, FriendLifts } from "@topset/schema/friendLifts.ts";
import { DEFAULT_SHARING } from "@topset/schema/friends.ts";
import type { TrainedLift } from "@topset/schema/friendPage.ts";
import type { FriendSharing } from "@topset/schema/friends.ts";
import type { AthleteID, CatalogExerciseID } from "@topset/schema/ids.ts";
import type { Exposure } from "@topset/training/exposures.ts";
import { GAIN_DAYS } from "@topset/training/liftStrength.ts";
import { addDays } from "@topset/training/weeks.ts";
import type { Caller, Deps } from "./caller.ts";
import { trainingCatalog } from "./catalog.ts";
import { gainOf, levelOf, sharedSet, topSetOf } from "./friendFigures.ts";
import type { Lifter } from "./friendFigures.ts";
import { loadLifters } from "./friendLoad.ts";
import { friendIdsOf, sharingOf } from "./friendships.ts";
import { friendWeight } from "./friendWeight.ts";

/** "Times" counts this many days back, today included. */
const TIMES_DAYS = 28;

export const sharesLifts = (shares: Pick<FriendSharing, "days" | "strength">): boolean =>
  shares.days && shares.strength;

/** Whether a lift's load is what was on the bar. On a pull-up it is mostly the friend's body weight, which no switch shares. */
export function showsLoad(exerciseId: string): boolean {
  const exercise = trainingCatalog().get(exerciseId);
  return exercise?.tracking === "weight_reps" && exercise.loading_type !== "bodyweight";
}

/** Every weighted lift trained in the last 12 weeks. */
export function liftsToCompare(lifter: Lifter): string[] {
  const from = addDays(lifter.today, -GAIN_DAYS);
  return [...lifter.history]
    .filter(([id, exposures]) => showsLoad(id) && exposures.some((e) => e.e1rm_lb !== null && e.local_date >= from))
    .map(([id]) => id);
}

/** Every lift the friend shows as a row of the list on their page: whichever they trained last first, or A to Z when that would tell their days. */
export function trainedLifts(lifter: Lifter, shares: FriendSharing): TrainedLift[] {
  if (!shares.strength) {
    return [];
  }
  const rows = liftsToCompare(lifter).map((id): TrainedLift => {
    const exposures = lifter.history.get(id) ?? [];
    return {
      exercise_id: id,
      last_date: shares.days ? (exposures.at(-1)?.local_date ?? null) : null,
      e1rm_lb: shares.weights ? (exposures.findLast((e) => e.e1rm_lb !== null)?.e1rm_lb ?? null) : null,
      weight: shares.weights ? friendWeight(exposures, lifter.today, shares.days) : null,
      gain_pct: gainOf(lifter, id),
    };
  });
  return rows.toSorted(
    (a, b) => (b.last_date ?? "").localeCompare(a.last_date ?? "") || a.exercise_id.localeCompare(b.exercise_id),
  );
}

const gainFrom = (start: number | null, e1rm: number | null): number | null =>
  start === null || e1rm === null || start <= 0 ? null : Math.round((e1rm / start - 1) * 1000) / 10;

function daysOf(exposures: readonly Exposure[], weights: boolean): FriendLiftHistory["days"] {
  const start = exposures.find((e) => e.e1rm_lb !== null)?.e1rm_lb ?? null;
  return exposures.map((e) => ({
    local_date: e.local_date,
    gain_pct: gainFrom(start, e.e1rm_lb),
    e1rm_lb: weights ? e.e1rm_lb : null,
    top_set: weights ? topSetOf(e.top_set) : null,
    sets: weights ? e.sets.map(sharedSet) : [],
  }));
}

/** Each friend's last 6 months on the lift, whoever trained it last first; one friend's when asked for one. */
export async function friendLifts(
  deps: Deps,
  caller: Caller,
  { exerciseId, friendId }: { readonly exerciseId: CatalogExerciseID; readonly friendId?: AthleteID | undefined },
): Promise<FriendLifts> {
  const none: FriendLifts = { exercise_id: exerciseId, friends: [] };
  if (!showsLoad(exerciseId)) {
    return none;
  }
  const everyone = (await friendIdsOf(deps, caller)).filter((id) => friendId === undefined || id === friendId);
  const sharing = await sharingOf(deps, caller, everyone);
  const friendIds = everyone.filter((id) => sharesLifts(sharing.get(id) ?? DEFAULT_SHARING));
  if (friendIds.length === 0) {
    return none;
  }
  const lifters = await loadLifters(deps, caller, { friendIds, exerciseIds: [exerciseId] });
  const friends = lifters
    .filter((lifter) => lifter.id !== caller.athleteId && liftsToCompare(lifter).includes(exerciseId))
    .map((lifter): FriendLiftHistory => {
      const exposures = lifter.history.get(exerciseId) ?? [];
      const { weights } = sharing.get(lifter.id) ?? DEFAULT_SHARING;
      const from = addDays(lifter.today, 1 - TIMES_DAYS);
      return {
        athlete_id: lifter.id,
        display_name: lifter.athlete.display_name,
        weights,
        level: levelOf(lifter, exerciseId),
        gain_pct: gainOf(lifter, exerciseId),
        times: exposures.filter((e) => e.local_date >= from).length,
        days: daysOf(exposures, weights),
      };
    })
    .toSorted((a, b) => (b.days.at(-1)?.local_date ?? "").localeCompare(a.days.at(-1)?.local_date ?? ""));
  return { exercise_id: exerciseId, friends };
}
