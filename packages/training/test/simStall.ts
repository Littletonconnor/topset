// A stall that runs too long: more than 9 workouts in a row at one load,
// with no rep gain and nothing from Topset to change it.
import type { Finding } from "./simChecks.ts";
import type { LiftLog } from "./simSession.ts";

type Found = Omit<Finding, "lifter" | "lift">;

/** No stall runs past this many workouts without a change to load or reps. */
const STALL_LIMIT = 9;

/** Reps across the working sets: what a stuck lift fails to add to, one set at a time or all at once. */
function allReps(log: LiftLog): number {
  return log.sets.reduce((sum, s) => sum + (s.reps ?? 0), 0);
}

/** The load of the first working set, which moves up before the others on a small lift. */
function firstLoad(log: LiftLog): number {
  return log.sets[0]?.load_lb ?? log.start;
}

/** More than STALL_LIMIT workouts in a row at the same load with no more reps and no change from Topset. */
export function longStall(logs: readonly LiftLog[]): Found[] {
  let run = 0;
  let last: LiftLog | null = null;
  for (const log of logs.filter((l) => !l.deload && l.kit !== "time")) {
    const same = last !== null && firstLoad(log) === firstLoad(last) && allReps(log) <= allReps(last);
    const kept = log.result.decision === "hold" || log.result.decision === "add_reps";
    run = same && kept ? run + 1 : 0;
    last = log;
    if (run > STALL_LIMIT) {
      return [
        { date: log.date, check: "long stall", detail: `${run} workouts at ${log.start}: ${log.result.because}` },
      ];
    }
  }
  return [];
}
