// Block goals: one set to hit on each main lift by a block's end, such as
// 260 × 5. Topset suggests each from the lift's pace, the lifter changes any
// of them, and every weekly check-in says how each is going. Underneath, a
// goal and the lifter's sets are compared by e1RM, so a 270 × 3 counts toward
// 260 × 5; the lifter only ever reads sets. A goal set means those reps all
// out (no reps left), and "now" is the lifter's best e1RM shown as that many
// reps all out, so the two read the same way. Worked in the same order in
// Swift, so both give the same pound.
import { epleyRir, loadForReps } from "./e1rm.ts";

/** Within this share of a goal's e1RM of where the lift should be by now, it is on pace. */
export const ON_PACE_SHARE = 0.01;
/** A suggested goal is at least this many load steps above where the lift starts. */
export const MIN_GOAL_STEPS = 1;
/** Goals are suggested for sets of this many reps at most; a range's bottom above it counts as this. */
export const MAX_GOAL_REPS = 10;

/** An easy goal asks for this share of the suggested climb, a stretch goal for that one. */
export const EASY_SHARE = 0.6;
export const STRETCH_SHARE = 1.4;

export interface GoalSuggestInput {
  /** The lift's best e1RM when the block starts. */
  readonly start_max_lb: number;
  /** The lift's pace, pounds of e1RM a week (Pace.lb_per_week); null or under zero suggests the smallest step up. */
  readonly lb_per_week: number | null;
  /** Training weeks in the block, lighter weeks left out. */
  readonly weeks: number;
  /** The bottom of the lift's rep range, or its reps. */
  readonly reps: number;
  /** The lift's load step (stepFor). Goals land on it. */
  readonly step_lb: number;
}

export interface GoalSet {
  readonly load_lb: number;
  readonly reps: number;
}

/** The set `e1rm` is worth at `reps` all out, rounded down to the step: what "now" and a suggestion show. */
export function setAt(e1rmLb: number, reps: number, stepLb: number): GoalSet {
  const step = stepLb > 0 ? stepLb : 5;
  const load = Math.floor(loadForReps(e1rmLb, reps, 0) / step + 1e-9) * step;
  return { load_lb: Math.max(0, load), reps };
}

/** A goal set's e1RM: its reps all out. */
export function goalE1rm(goal: GoalSet): number {
  return epleyRir(goal.load_lb, goal.reps, 0);
}

/** The goal Topset suggests: the start projected to the block's end at the lift's pace, at least one step up. */
export function suggestGoal(input: GoalSuggestInput): GoalSet {
  const reps = Math.min(MAX_GOAL_REPS, Math.max(1, Math.round(input.reps)));
  const gain = Math.max(0, input.lb_per_week ?? 0) * Math.max(0, input.weeks);
  const start = setAt(input.start_max_lb, reps, input.step_lb);
  const projected = setAt(input.start_max_lb + gain, reps, input.step_lb);
  const floor = start.load_lb + MIN_GOAL_STEPS * (input.step_lb > 0 ? input.step_lb : 5);
  return { load_lb: Math.max(projected.load_lb, floor), reps };
}

export interface GoalChoices {
  /** Null when the suggestion is already the smallest step up. */
  readonly easy: GoalSet | null;
  /** What Topset suggests. */
  readonly challenging: GoalSet;
  readonly stretch: GoalSet;
}

/** The three goals to pick from: the suggestion, and a smaller and a bigger climb, in whole load steps. */
export function goalChoices(input: GoalSuggestInput): GoalChoices {
  const challenging = suggestGoal(input);
  const step = input.step_lb > 0 ? input.step_lb : 5;
  const start = setAt(input.start_max_lb, challenging.reps, step).load_lb;
  const steps = Math.round((challenging.load_lb - start) / step);
  const easy = Math.max(MIN_GOAL_STEPS, Math.round(steps * EASY_SHARE));
  const stretch = Math.max(steps + 1, Math.round(steps * STRETCH_SHARE));
  const above = (count: number): GoalSet => ({ load_lb: start + count * step, reps: challenging.reps });
  return { easy: easy < steps ? above(easy) : null, challenging, stretch: above(stretch) };
}

export type GoalStatus = "reached" | "ahead" | "on_pace" | "behind" | "flat";

export interface GoalProgressInput {
  readonly goal: GoalSet;
  readonly start_max_lb: number;
  /** The best e1RM since the block started, or the start when there is none yet. */
  readonly now_max_lb: number;
  /** Training weeks done and in all, lighter weeks left out. */
  readonly weeks_done: number;
  readonly weeks: number;
  /** The lift's pace, pounds of e1RM a week; null before it has one. */
  readonly lb_per_week: number | null;
  /** The lift has stalled: its pace at or under zero for 3 sessions. */
  readonly stalled: boolean;
  readonly step_lb: number;
}

export interface GoalProgress {
  readonly status: GoalStatus;
  /** The best e1RM as a set at the goal's reps. */
  readonly now: GoalSet;
  /** Pounds between now and the goal at the goal's reps; 0 once reached. */
  readonly to_go_lb: number;
  /** 0 when empty (the start) to 1 at the goal, for the bar. */
  readonly share: number;
  /** Whole weeks behind where the lift should be by now, at its expected weekly gain; 0 unless behind. */
  readonly weeks_behind: number;
  /** Where the lift ends at its pace, as a set at the goal's reps; null without a pace. */
  readonly projected: GoalSet | null;
}

/** How one goal is going. */
export function goalProgress(input: GoalProgressInput): GoalProgress {
  const goal = goalE1rm(input.goal);
  const now = setAt(input.now_max_lb, input.goal.reps, input.step_lb);
  const span = goal - input.start_max_lb;
  const share = span <= 0 ? 1 : Math.min(1, Math.max(0, (input.now_max_lb - input.start_max_lb) / span));
  const toGo = Math.max(0, input.goal.load_lb - now.load_lb);
  const weeks = Math.max(1, input.weeks);
  const done = Math.min(weeks, Math.max(0, input.weeks_done));
  const expected = input.start_max_lb + (span * done) / weeks;
  const weekly = span / weeks;
  const left = weeks - done;
  const projected =
    input.lb_per_week === null
      ? null
      : setAt(input.now_max_lb + Math.max(0, input.lb_per_week) * left, input.goal.reps, input.step_lb);
  const base = { now, share: Math.round(share * 100) / 100, projected };
  if (input.now_max_lb >= goal) {
    return { ...base, status: "reached", to_go_lb: 0, weeks_behind: 0 };
  }
  const band = goal * ON_PACE_SHARE;
  if (input.stalled) {
    return { ...base, status: "flat", to_go_lb: toGo, weeks_behind: 0 };
  }
  if (input.now_max_lb > expected + band) {
    return { ...base, status: "ahead", to_go_lb: toGo, weeks_behind: 0 };
  }
  if (input.now_max_lb >= expected - band) {
    return { ...base, status: "on_pace", to_go_lb: toGo, weeks_behind: 0 };
  }
  const behind = weekly <= 0 ? 1 : Math.max(1, Math.round((expected - input.now_max_lb) / weekly));
  return { ...base, status: "behind", to_go_lb: toGo, weeks_behind: behind };
}
