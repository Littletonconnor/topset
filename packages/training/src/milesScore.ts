// Runs between friends: a weekly miles duel, scored on
// raw distance or, with "Even it out", as a percent of each runner's own
// weekly average, and the monthly miles goal a group or a club shares. The
// server runs it; the phone shows the result.

const METRES_PER_MILE = 1609.344;
/** The weekly distance a runner with no recent runs is evened against: 5 km. */
export const DEFAULT_WEEK_METRES = 5000;
/** Weeks before a duel's start that make a runner's usual week. */
export const USUAL_WEEKS = 4;
/** What a goal adds to the group's distance last month. */
const GOAL_RISE = 0.05;
/** A member's share of a goal when nobody ran last month: 20 miles. */
const FIRST_GOAL_METRES = 20 * METRES_PER_MILE;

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

/**
 * The goal Topset suggests for a month: last month's group distance plus 5%,
 * rounded to a whole mile (to 5 km for kilometres), or 20 miles a member
 * when nobody ran.
 */
export function suggestedGoal(lastMonthMetres: number, members: number, unit: "mi" | "km"): number {
  const step = unit === "mi" ? METRES_PER_MILE : 5000;
  const raw = lastMonthMetres > 0 ? lastMonthMetres * (1 + GOAL_RISE) : FIRST_GOAL_METRES * Math.max(1, members);
  return Math.max(1, Math.round(raw / step)) * step;
}

/** A goal is reached once the group's distance meets it. */
export const milesGoalReached = (metres: number, goalMetres: number): boolean => goalMetres > 0 && metres >= goalMetres;

/** Whole months before this one that make a member's usual month. */
export const USUAL_MONTHS = 3;

/** A member's usual month: the average of the months given that had runs, or 0 with none. */
export function usualMonth(monthTotals: readonly number[]): number {
  const ran = monthTotals.filter((metres) => metres > 0);
  return ran.length === 0 ? 0 : ran.reduce((sum, metres) => sum + metres, 0) / ran.length;
}

export interface GoalChoices {
  readonly easy: number;
  readonly challenging: number;
  readonly stretch: number;
}

/** Shares of the club's usual month each choice asks for. */
const CHOICE_SHARES = { easy: 0.9, challenging: 1.1, stretch: 1.25 } as const;
/** The choices when nobody has run yet: 20, 30, 40 mi or 30, 50, 70 km. */
const FIRST_CHOICES = { mi: [20, 30, 40], km: [30, 50, 70] } as const;

/**
 * Easy, Challenging and Stretch goals for a club whose members usually run
 * `usualMetres` a month between them: 90%, 110% and 125% of it in whole
 * miles (or km), each at least one more than the last.
 */
export function goalChoices(usualMetres: number, unit: "mi" | "km"): GoalChoices {
  const step = unit === "mi" ? METRES_PER_MILE : 1000;
  const whole = (share: number) => Math.max(1, Math.round((usualMetres * share) / step));
  const [easy, second, third]: readonly [number, number, number] =
    usualMetres > 0
      ? [whole(CHOICE_SHARES.easy), whole(CHOICE_SHARES.challenging), whole(CHOICE_SHARES.stretch)]
      : FIRST_CHOICES[unit];
  const challenging = Math.max(second, easy + 1);
  const stretch = Math.max(third, challenging + 1);
  return { easy: easy * step, challenging: challenging * step, stretch: stretch * step };
}
