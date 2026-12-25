// Relay: one baton, a leg each. A leg is that person's share of their own usual
// distance, so everyone's is as hard as the next. Only what the one with
// the baton walks and runs while they have it counts. The baton reaching the
// flag in time wins it for everyone.
import type { Effort } from "./gameEfforts.ts";
import { DEFAULT_WEEK_METRES } from "./milesScore.ts";

const MILE = 1609.344;
/** Legs come out in whole hundreds of metres. */
const STEP = 100;

/** One person's leg: their usual week over the days it runs, split by how many carry the baton; a mile at least. */
export function legMetres(usualWeek: number | null, days: number, people: number): number {
  const share = ((usualWeek ?? DEFAULT_WEEK_METRES) * (days / 7)) / Math.max(1, people);
  return Math.max(MILE, Math.round(share / STEP) * STEP);
}

export interface Runner {
  readonly id: string;
  readonly leg_m: number;
  /** Their workouts on the challenge's days, in any order. */
  readonly efforts: readonly Effort[];
}

export interface Leg {
  readonly id: string;
  readonly leg_m: number;
  /** How much of their leg they have done. */
  readonly metres: number;
  /** They have the baton. */
  readonly baton: boolean;
}

export interface Relay {
  readonly legs: readonly Leg[];
  /** When the baton reached the flag; null until it has. */
  readonly finished_at: string | null;
}

/** Where the baton is, the runners in the order they carry it. */
export function relayNow(runners: readonly Runner[]): Relay {
  let since: string | null = "";
  const legs = runners.map((runner): Leg => {
    const from: string | null = since;
    if (from === null) {
      return { id: runner.id, leg_m: runner.leg_m, metres: 0, baton: false };
    }
    const outings = runner.efforts.filter((e) => e.metres > 0 && e.at > from);
    let metres = 0;
    for (const outing of outings.toSorted((a, b) => a.at.localeCompare(b.at))) {
      metres += outing.metres;
      if (metres >= runner.leg_m) {
        since = outing.at;
        return { id: runner.id, leg_m: runner.leg_m, metres: runner.leg_m, baton: false };
      }
    }
    since = null;
    return { id: runner.id, leg_m: runner.leg_m, metres, baton: true };
  });
  return { legs, finished_at: since === "" ? null : since };
}
