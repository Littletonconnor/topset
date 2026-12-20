// A runner's records, from their runs: the fastest mile (or km, for a lifter on
// kilograms), the fastest 5K, 10K and half marathon, the longest run and the
// most distance in one calendar week. Splits come from the run's own per-mile
// or per-km data when it has them; a typed run gives its average pace instead.
import { weekStart } from "./weeks.ts";

/** The catalog's runs: the exercises a run is logged as, outside first. */
export const RUN_EXERCISES: readonly string[] = ["outdoor-run", "treadmill-run", "curved-treadmill-run"];

/** True for an exercise that is a run. */
export function isRun(exerciseId: string): boolean {
  return RUN_EXERCISES.includes(exerciseId);
}

/** The catalog's walks: the exercises a walk is logged as, outside first. A hike counts as a walk. */
export const WALK_EXERCISES: readonly string[] = ["walk", "treadmill-walk", "incline-treadmill-walk", "hike"];

/** True for an exercise that is a walk or a hike. Running challenges and clubs count runs only. */
export function isWalk(exerciseId: string): boolean {
  return WALK_EXERCISES.includes(exerciseId);
}

/** One split of a run: usually a whole mile or km, the last one shorter. */
export interface RunSplit {
  readonly metres: number;
  readonly seconds: number;
}

/** One run: its day, distance, time (null when only distance was logged) and splits. */
export interface RunInput {
  readonly local_date: string;
  readonly metres: number;
  readonly seconds: number | null;
  readonly splits: readonly RunSplit[];
}

/** The unit splits and the fastest split are counted in. */
export type RunUnit = "mi" | "km";

export type EffortKey = "5k" | "10k" | "half";

export interface RunRecord {
  readonly value: number;
  readonly local_date: string;
}

export interface RunRecords {
  /** Seconds for the fastest whole mile or km. */
  readonly fastest_split: RunRecord | null;
  /** Seconds for each distance reached, at the best average pace of a run at least that long. */
  readonly efforts: readonly (RunRecord & { readonly key: EffortKey })[];
  /** Metres. */
  readonly longest: RunRecord | null;
  /** Metres in one Monday-to-Sunday week; local_date is the Monday. */
  readonly most_week: RunRecord | null;
}

export const METRES_PER_RUN_UNIT: Record<RunUnit, number> = { mi: 1609.344, km: 1000 };

export const EFFORTS: readonly { readonly key: EffortKey; readonly metres: number }[] = [
  { key: "5k", metres: 5000 },
  { key: "10k", metres: 10_000 },
  { key: "half", metres: 21_097.5 },
];

/** A split this close to a whole unit counts as one: GPS rarely lands exactly. */
const WHOLE_SPLIT = 0.99;

function roundHalfAway(value: number): number {
  return Math.sign(value) * Math.round(Math.abs(value));
}

/** Seconds per mile or km over the whole run; null without a time or distance. */
export function runPace(run: Pick<RunInput, "metres" | "seconds">, unit: RunUnit): number | null {
  if (run.seconds === null || run.seconds <= 0 || run.metres <= 0) {
    return null;
  }
  return roundHalfAway((run.seconds / run.metres) * METRES_PER_RUN_UNIT[unit]);
}

/** The smaller value wins (or the larger, with `most`); a tie keeps the earlier day. */
function better(current: RunRecord | null, next: RunRecord, most = false): RunRecord {
  if (current === null) {
    return next;
  }
  const beats = most ? next.value > current.value : next.value < current.value;
  const ties = next.value === current.value && next.local_date < current.local_date;
  return beats || ties ? next : current;
}

function fastestSplit(runs: readonly RunInput[], unit: RunUnit): RunRecord | null {
  const unitMetres = METRES_PER_RUN_UNIT[unit];
  let best: RunRecord | null = null;
  for (const run of runs) {
    const whole = run.splits.filter((split) => split.metres >= unitMetres * WHOLE_SPLIT && split.seconds > 0);
    for (const split of whole) {
      const value = roundHalfAway((split.seconds / split.metres) * unitMetres);
      best = better(best, { value, local_date: run.local_date });
    }
    const pace = whole.length === 0 && run.metres >= unitMetres * WHOLE_SPLIT ? runPace(run, unit) : null;
    if (pace !== null) {
      best = better(best, { value: pace, local_date: run.local_date });
    }
  }
  return best;
}

function mostWeek(runs: readonly RunInput[]): RunRecord | null {
  const weeks = new Map<string, number>();
  for (const run of runs) {
    const monday = weekStart(run.local_date);
    weeks.set(monday, (weeks.get(monday) ?? 0) + run.metres);
  }
  let best: RunRecord | null = null;
  for (const [monday, metres] of weeks) {
    if (metres > 0) {
      best = better(best, { value: Math.round(metres * 10) / 10, local_date: monday }, true);
    }
  }
  return best;
}

/** Every record a set of runs holds. Runs can come in any order. */
export function runRecords(runs: readonly RunInput[], unit: RunUnit): RunRecords {
  const efforts: (RunRecord & { key: EffortKey })[] = [];
  for (const effort of EFFORTS) {
    let best: RunRecord | null = null;
    for (const run of runs) {
      if (run.seconds !== null && run.seconds > 0 && run.metres >= effort.metres) {
        const value = roundHalfAway((run.seconds / run.metres) * effort.metres);
        best = better(best, { value, local_date: run.local_date });
      }
    }
    if (best !== null) {
      efforts.push({ key: effort.key, ...best });
    }
  }
  let longest: RunRecord | null = null;
  for (const run of runs) {
    if (run.metres > 0) {
      longest = better(longest, { value: run.metres, local_date: run.local_date }, true);
    }
  }
  return { fastest_split: fastestSplit(runs, unit), efforts, longest, most_week: mostWeek(runs) };
}
