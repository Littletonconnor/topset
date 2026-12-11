// What an AI asks of one lift beyond its e1RM: the heaviest load done for the
// usual rep counts, and how hard familiar loads have felt over time.
import type { Exposure } from "@topset/training/exposures.ts";
import { setLine } from "./display.ts";

const REP_MAX_COUNTS = [1, 3, 5, 8, 10, 12];
/** rpe_at_load shows at most this many load × reps pairs. */
const RATED_PAIRS = 2;

export interface RepMax {
  readonly reps: number;
  readonly load_lb: number;
  readonly date: string;
}

/**
 * Heaviest load done for at least n reps, for each usual n. A count whose best
 * a higher count matches is left out: 265 × 8 is also the 1, 3 and 5 rep best,
 * and saying so four times tells an AI nothing.
 */
export function repMaxes(exposures: readonly Exposure[]): RepMax[] {
  const all = REP_MAX_COUNTS.flatMap((reps) => {
    let best: RepMax | null = null;
    for (const exposure of exposures) {
      for (const set of exposure.sets) {
        if (set.reps >= reps && (best === null || set.load_lb > best.load_lb)) {
          best = { reps, load_lb: set.load_lb, date: exposure.local_date };
        }
      }
    }
    return best === null ? [] : [best];
  });
  return all.filter((max, i) => !all.slice(i + 1).some((higher) => higher.load_lb >= max.load_lb));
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
