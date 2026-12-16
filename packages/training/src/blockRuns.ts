// A program that stopped and later picked up again runs in pieces: weeks 1 to
// 3 from its first day, then week 3 again from the day it resumed. Each piece
// is a run. A date between a stop and the next resume is in no program week.
import { addDays, daysBetween } from "./weeks.ts";

/** One time a stopped program picked up again. */
export interface BlockResume {
  /** The last day it ran before it stopped. */
  readonly stopped_on: string;
  /** The day it picked up again; week `week` starts that day. */
  readonly resumed_on: string;
  /** The program week it picked up at. */
  readonly week: number;
}

/** One stretch of a program's weeks: week `week` starts on `from`, and it ran through `until`. */
export interface BlockRun {
  readonly from: string;
  readonly week: number;
  /** The last day of the run, or null for the run going on now. */
  readonly until: string | null;
}

/** The runs of a program that started on `start`, oldest first. */
export function blockRuns(start: string, resumes: readonly BlockResume[] = []): BlockRun[] {
  const runs: BlockRun[] = [];
  let from = start;
  let week = 1;
  for (const resume of resumes.toSorted((a, b) => a.resumed_on.localeCompare(b.resumed_on))) {
    runs.push({ from, week, until: resume.stopped_on });
    from = resume.resumed_on;
    week = resume.week;
  }
  runs.push({ from, week, until: null });
  return runs;
}

/** The run a date falls in: null before the first day, or between a stop and the next resume. */
export function runOf(runs: readonly BlockRun[], localDate: string): BlockRun | null {
  for (let index = runs.length - 1; index >= 0; index -= 1) {
    const run = runs[index];
    if (run !== undefined && localDate >= run.from) {
      return run.until !== null && localDate > run.until ? null : run;
    }
  }
  return null;
}

/** The program week a date in a run falls in. */
export function runWeek(run: BlockRun, localDate: string): number {
  return run.week + Math.floor(daysBetween(run.from, localDate) / 7);
}

/** The first day of the program week a date in a run falls in. */
export function runWeekStart(run: BlockRun, localDate: string): string {
  return addDays(run.from, 7 * Math.floor(daysBetween(run.from, localDate) / 7));
}

/** The first day of a program week, in the latest run that holds it. */
export function weekFirstDay(runs: readonly BlockRun[], week: number): string {
  const run = runs.findLast((candidate) => candidate.week <= week) ?? runs[0];
  return run === undefined ? "" : addDays(run.from, 7 * (week - run.week));
}
