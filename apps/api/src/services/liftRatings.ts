// What an AI asks of one lift beyond its e1RM: its records for 1 to 10 reps,
// and how hard familiar loads have felt over time.
import { formatDay, formatLb, formatSet } from "@topset/training/display.ts";
import type { Exposure } from "@topset/training/exposures.ts";
import { repRecords } from "@topset/training/records.ts";
import { setLine } from "./display.ts";

/** rpe_at_load shows at most this many load × reps pairs. */
const RATED_PAIRS = 2;

/**
 * Records for 1 to 10 reps from every work set, with what the latest e1RM
 * gives for each count now. The app's Exercise screen shows the same table.
 */
export function records(exposures: readonly Exposure[]) {
  const sessions = exposures.map((e) => ({ day: e.local_date, sets: e.sets }));
  const latest = exposures.findLast((e) => e.e1rm_lb !== null)?.e1rm_lb ?? null;
  return repRecords(sessions, latest).map((row) => {
    const best = row.best === null ? null : { load_lb: row.best.load_lb, reps: row.best.reps, date: row.best.day };
    const done = best === null ? null : `${formatSet({ ...best, rpe: null })}, ${formatDay(best.date)}`;
    const now = row.estimate_lb === null ? null : `est. ${formatLb(row.estimate_lb)} now`;
    return { reps: row.reps, best, estimate_lb: row.estimate_lb, display: [done, now].filter(Boolean).join("; ") };
  });
}

interface Pair {
  readonly load_lb: number;
  readonly reps: number;
  /** One rating per session, oldest first: the easiest that session gave this load × reps. */
  readonly rpes: number[];
}

function ratedPairs(exposures: readonly Exposure[]): Pair[] {
  const pairs = new Map<string, Pair>();
  for (const exposure of exposures) {
    const easiest = new Map<string, { load_lb: number; reps: number; rpe: number }>();
    for (const set of exposure.sets) {
      if (set.rpe === null) {
        continue;
      }
      const key = `${set.load_lb}x${set.reps}`;
      const seen = easiest.get(key);
      if (seen === undefined || set.rpe < seen.rpe) {
        easiest.set(key, { load_lb: set.load_lb, reps: set.reps, rpe: set.rpe });
      }
    }
    for (const [key, set] of easiest) {
      const pair = pairs.get(key) ?? { load_lb: set.load_lb, reps: set.reps, rpes: [] };
      pair.rpes.push(set.rpe);
      pairs.set(key, pair);
    }
  }
  return [...pairs.values()];
}

function direction(change: number): "easier" | "same" | "harder" {
  if (change < 0) {
    return "easier";
  }
  return change > 0 ? "harder" : "same";
}

/** The load × reps rated in the most sessions (heavier first on a tie), first rating against last. */
export function rpeAtLoad(exposures: readonly Exposure[]) {
  return ratedPairs(exposures)
    .filter((pair) => pair.rpes.length >= 2)
    .toSorted((a, b) => b.rpes.length - a.rpes.length || b.load_lb - a.load_lb || b.reps - a.reps)
    .slice(0, RATED_PAIRS)
    .map((pair) => {
      const first = pair.rpes[0] ?? 0;
      const last = pair.rpes.at(-1) ?? first;
      const line = (rpe: number) => setLine({ load_lb: pair.load_lb, reps: pair.reps, rpe });
      return {
        load_lb: pair.load_lb,
        display: `${line(first)} → ${line(last)}`,
        sessions: pair.rpes.length,
        direction: direction(last - first),
      };
    });
}
