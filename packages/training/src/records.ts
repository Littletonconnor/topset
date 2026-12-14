// Records per lift: the heaviest load done for each rep count from 1 to 10,
// when, and what the current e1RM says those reps would take now.
import { loadForReps } from "./e1rm.ts";

/** Rep counts the records table lists, 1 to this. */
export const RECORD_REPS = 10;

export interface RecordSet {
  readonly load_lb: number;
  readonly reps: number;
}

export interface RecordSession<Day> {
  readonly day: Day;
  /** Working sets only: a warm-up is never a record. */
  readonly sets: readonly RecordSet[];
}

export interface RepRecord<Day> {
  readonly reps: number;
  /**
   * The heaviest load done for at least `reps`, or null. Its own `reps` can be
   * more: 125 × 5 is also the 4-rep best when nothing heavier went 4.
   */
  readonly best: { readonly load_lb: number; readonly reps: number; readonly day: Day } | null;
  /** The load for `reps` with none left at the e1RM, whole lb; null without one. */
  readonly estimate_lb: number | null;
}

type Best<Day> = NonNullable<RepRecord<Day>["best"]>;

/** Heavier wins; on a tie the set closer to the count, then the earlier day. */
function better<Day>(set: Best<Day>, than: Best<Day> | null): boolean {
  if (than === null || set.load_lb !== than.load_lb) {
    return than === null || set.load_lb > than.load_lb;
  }
  if (set.reps !== than.reps) {
    return set.reps < than.reps;
  }
  return set.day < than.day;
}

/** The heaviest set at each exact count, sets past RECORD_REPS counting for it. */
function exactBests<Day>(sessions: readonly RecordSession<Day>[]): (Best<Day> | null)[] {
  const exact: (Best<Day> | null)[] = Array.from({ length: RECORD_REPS + 1 }, () => null);
  for (const session of sessions) {
    for (const set of session.sets) {
      const count = Math.min(set.reps, RECORD_REPS);
      const candidate = { load_lb: set.load_lb, reps: set.reps, day: session.day };
      if (set.reps > 0 && set.load_lb > 0 && better(candidate, exact[count] ?? null)) {
        exact[count] = candidate;
      }
    }
  }
  return exact;
}

/**
 * One row per rep count, 1 to RECORD_REPS. One pass over the sets keeps the
 * heaviest per exact count; a second, from 10 down, lets a heavier set for
 * more reps stand for fewer.
 */
export function repRecords<Day>(sessions: readonly RecordSession<Day>[], e1rmLb: number | null): RepRecord<Day>[] {
  const exact = exactBests(sessions);
  const rows: RepRecord<Day>[] = [];
  let above: Best<Day> | null = null;
  for (let reps = RECORD_REPS; reps >= 1; reps -= 1) {
    const own = exact[reps] ?? null;
    if (own !== null && (above === null || own.load_lb >= above.load_lb)) {
      above = own;
    }
    rows.push({ reps, best: above, estimate_lb: e1rmLb === null ? null : Math.round(loadForReps(e1rmLb, reps, 0)) });
  }
  return rows.toReversed();
}
