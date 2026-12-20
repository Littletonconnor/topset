// How much effort room a lift's recent sessions left under the RPE target,
// and whether its ratings are practised enough to move load.
import { atThisLoad, rpeForTarget } from "./judged.ts";
import type { Judged } from "./judged.ts";

/** Sessions with a set at RPE 9 or 10 before this lift's ratings move load. */
export const TRUSTED_SESSIONS = 4;

/** Whether this lift's ratings are practised enough to move load: 4 sessions with a set at RPE 9+. */
export function trustedRatings(judged: Judged): boolean {
  const near = judged.input.history.filter(
    (e) => e.deload !== true && e.sets.some((s) => s.type !== "warmup" && (s.rpe ?? 0) >= 9),
  );
  return near.length >= TRUSTED_SESSIONS;
}

export function median(values: readonly number[]): number {
  const sorted = values.toSorted((a, b) => a - b);
  const mid = Math.floor(sorted.length / 2);
  return sorted.length % 2 === 1 ? (sorted[mid] ?? 0) : ((sorted[mid - 1] ?? 0) + (sorted[mid] ?? 0)) / 2;
}

/**
 * Points of room under the RPE target (negative: over it) in each of the last 3 rated sessions at this load, newest
 * first, with reps past the top counted as room.
 */
export function effortRooms(judged: Judged): number[] {
  const top = judged.input.prescription.rpe?.max;
  return top === undefined
    ? []
    : atThisLoad(judged, 3).flatMap((sets) => {
        const rated = sets.map((s) => rpeForTarget(s, judged.input)).filter((r) => r !== null);
        return rated.length === 0 ? [] : [top - Math.max(...rated)];
      });
}

/** The median of `effortRooms`; null with fewer than 2, since one session is not a trend. */
export function effortRoom(judged: Judged): number | null {
  const rooms = effortRooms(judged);
  return rooms.length >= 2 ? median(rooms) : null;
}
