// The first workout after a deload week: it plans no less than the lifter
// lifted before it, unless that workout asked for a lighter load.
import type { Finding } from "./simChecks.ts";
import type { LiftLog } from "./simSession.ts";

type Found = Omit<Finding, "lifter" | "lift">;

/** The heaviest load a workout planned: its first set's, on a lift moving up one set at a time. */
function plannedAfter(prev: LiftLog, log: LiftLog): number | null {
  return log.planned === null || log.layoff !== null ? null : (prev.result.first_sets?.load_lb ?? log.planned);
}

/** The load due back: what was lifted before the deload, or what a drop asked for then. */
function due(before: LiftLog): number {
  return before.result.decision === "drop" ? (before.result.load_lb ?? before.start) : before.start;
}

export function deloadReturn(logs: readonly LiftLog[]): Found[] {
  return logs.flatMap((log, i) => {
    const prev = logs[i - 1];
    const before = logs.slice(0, i).findLast((l) => !l.deload);
    if (log.deload || prev?.deload !== true || before === undefined) {
      return [];
    }
    const planned = plannedAfter(prev, log);
    // Lighter means more help on an assisted lift.
    const sign = log.kit === "machine" && log.lift.startsWith("assisted") ? -1 : 1;
    if (planned === null || (due(before) - planned) * sign <= 1e-6) {
      return [];
    }
    const detail = `planned ${planned} after a deload, ${due(before)} before`;
    return [{ date: log.date, check: "deload return", detail }];
  });
}
