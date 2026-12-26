// The first workout after a deload week: it plans no less than the lifter
// lifted before it, unless that workout asked for a lighter load.
import { repsOf, tooFew } from "../src/progression/bigStep.ts";
import type { Finding } from "./simChecks.ts";
import type { LiftLog } from "./simSession.ts";

type Found = Omit<Finding, "lifter" | "lift">;

/** The heaviest load a workout planned: its first set's, on a lift moving up one set at a time. */
function plannedAfter(prev: LiftLog, log: LiftLog): number | null {
  return log.planned === null || log.layoff !== null ? null : (prev.result.first_sets?.load_lb ?? log.planned);
}

/** The load the later sets were eased to when the first ones fell far short; null when they didn't. */
function eased(before: LiftLog): number | null {
  const { reps } = before.prescription;
  const heavy = before.sets.filter((s) => s.load_lb === before.start);
  const lighter = before.sets.find((s) => (s.load_lb ?? before.start) < before.start)?.load_lb ?? null;
  return reps !== null && heavy.length > 0 && tooFew(repsOf(heavy), reps) ? lighter : null;
}

/** The load due back: what was lifted before the deload, what its sets were eased to, or what a drop asked for then. */
function due(before: LiftLog): number {
  const dropped = before.result.decision === "drop" ? before.result.load_lb : null;
  return dropped ?? eased(before) ?? before.start;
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
