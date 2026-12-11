// Weekly flags on a lift: stall and RPE drift, both judged on the last three
// calendar weeks up to a date, so a check-in and the app agree.
import type { Exposure } from "./exposures.ts";
import { addDays, weekStart } from "./weeks.ts";

/** The flags look back this many calendar weeks, the current one included. */
export const FLAG_WEEKS = 3;
/** Both flags need at least this many sessions in the window. */
export const FLAG_MIN_EXPOSURES = 3;
/** RPE drift: the same load and reps rated at least this much harder. */
export const DRIFT_RPE = 1;

export interface LiftFlags {
  readonly stall: boolean;
  readonly rpe_drift: boolean;
}

/** Exposures in the flag window that ends on `asOf`. */
export function flagWindow(exposures: readonly Exposure[], asOf: string): Exposure[] {
  const from = addDays(weekStart(asOf), -7 * (FLAG_WEEKS - 1));
  return exposures.filter((e) => e.local_date >= from && e.local_date <= asOf);
}

/** Stall: at least 3 sessions with an e1RM in the window and no e1RM PR among them. */
export function isStalled(window: readonly Exposure[]): boolean {
  const rated = window.filter((e) => e.e1rm_lb !== null);
  if (rated.length < FLAG_MIN_EXPOSURES) {
    return false;
  }
  return !rated.some((e) => e.prs.some((pr) => pr.kind === "e1rm"));
}

/** Per session, the easiest RPE given to each load × reps (later sets tire, the first rating is fairest). */
function easiestRpeByLoadReps(exposure: Exposure): Map<string, number> {
  const byKey = new Map<string, number>();
  for (const set of exposure.sets) {
    if (set.rpe === null) {
      continue;
    }
    const key = `${set.load_lb}x${set.reps}`;
    byKey.set(key, Math.min(byKey.get(key) ?? set.rpe, set.rpe));
  }
  return byKey;
}

/** True when ratings never got easier and the last is at least 1 RPE above the first. */
function drifts(ratings: readonly number[]): boolean {
  const first = ratings[0];
  const last = ratings.at(-1);
  if (first === undefined || last === undefined || ratings.length < FLAG_MIN_EXPOSURES) {
    return false;
  }
  for (let i = 1; i < ratings.length; i += 1) {
    if ((ratings[i] ?? 0) < (ratings[i - 1] ?? 0)) {
      return false;
    }
  }
  return last - first >= DRIFT_RPE;
}

/** RPE drift: the same load × reps, in 3+ sessions in the window, rated steadily harder by 1 RPE or more. */
export function hasRpeDrift(window: readonly Exposure[]): boolean {
  const series = new Map<string, number[]>();
  for (const exposure of window) {
    for (const [key, rpe] of easiestRpeByLoadReps(exposure)) {
      const list = series.get(key);
      if (list === undefined) {
        series.set(key, [rpe]);
      } else {
        list.push(rpe);
      }
    }
  }
  return [...series.values()].some(drifts);
}

export function liftFlags(exposures: readonly Exposure[], asOf: string): LiftFlags {
  const window = flagWindow(exposures, asOf);
  return { stall: isStalled(window), rpe_drift: hasRpeDrift(window) };
}
