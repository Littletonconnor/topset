// Runs between friends: a weekly miles duel, scored on
// raw distance or, with "Even it out", as a percent of each runner's own
// weekly average. The server runs it; the phone shows the result.

/** The weekly distance a runner with no recent runs is evened against: 5 km. */
export const DEFAULT_WEEK_METRES = 5000;
/** Weeks before a duel's start that make a runner's usual week. */
export const USUAL_WEEKS = 4;
export interface RunDay {
  readonly local_date: string;
  readonly metres: number;
}

/** Metres run from `from` to `to`, inclusive. */
export function metresIn(runs: readonly RunDay[], span: { from: string; to: string }): number {
  return runs
    .filter((run) => run.local_date >= span.from && run.local_date <= span.to)
    .reduce((sum, run) => sum + run.metres, 0);
}

/** The average week over the 4 weeks before `startsOn`; null with no runs then. */
export function usualWeek(runs: readonly RunDay[], before: { from: string; to: string }): number | null {
  const total = metresIn(runs, before);
  return total > 0 ? total / USUAL_WEEKS : null;
}

/**
 * One side of a miles duel: whole metres, or with `even`, the distance as a
 * whole percent of the runner's usual week (5 km when they have none).
 */
export function milesScore(metres: number, usual: number | null, even: boolean): number {
  if (!even) {
    return Math.round(metres);
  }
  return Math.round((metres / (usual ?? DEFAULT_WEEK_METRES)) * 100);
}

/**
 * How much of a start each person gets on the trail: the gap between their
 * usual week and the biggest of the group's, over the days it runs. Someone with no
 * recent miles counts as usually covering 5 km.
 */
export function headStarts(usual: readonly (number | null)[], days: number): number[] {
  const weeks = usual.map((week) => week ?? DEFAULT_WEEK_METRES);
  const most = Math.max(...weeks);
  return weeks.map((week) => Math.round(((most - week) * days) / 7));
}
