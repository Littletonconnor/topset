// A week with nothing to fix: the coach's read found nothing in the way and a
// lift went up, so the answer is to change nothing.
import type { GoalSet } from "./blockGoals.ts";
import type { CoachCleared } from "./coachAnswer.ts";
import type { CoachInput, CoachLift, CoachPoint } from "./coachInput.ts";
import { SAME_LB, STUCK_WINDOW_DAYS } from "./coachInput.ts";
import { cleared, coachRead } from "./coachRead.ts";
import { eachOnce } from "./coachStuck.ts";
import { addDays } from "./weeks.ts";

/** Sessions before this week that a new best has to beat. */
const BEFORE = 2;

export interface CoachSteady {
  /** The lift that went up, a big one first, and the set it went up to. */
  readonly exercise_id: string;
  readonly set: GoalSet;
  /** How many of the program's lifts went up this week. */
  readonly lifts: number;
  readonly cleared: CoachCleared;
}

function top(points: readonly CoachPoint[]): CoachPoint | undefined {
  return points.toSorted((a, b) => b.e1rm_lb - a.e1rm_lb)[0];
}

/** This week's best set when it beats the weeks before at no less weight. */
function wentUp(lift: CoachLift, weekEnd: string): GoalSet | null {
  const [from, week] = [addDays(weekEnd, -STUCK_WINDOW_DAYS), addDays(weekEnd, -7)];
  const before = lift.points.filter((p) => p.local_date > from && p.local_date <= week);
  const now = top(lift.points.filter((p) => p.local_date > week && p.local_date <= weekEnd));
  const best = top(before);
  if (now === undefined || best === undefined || before.length < BEFORE) {
    return null;
  }
  return now.e1rm_lb > best.e1rm_lb + SAME_LB && now.set.load_lb >= best.set.load_lb ? now.set : null;
}

/** Null when something needs fixing, or no lift went up. */
export function coachSteady(input: CoachInput): CoachSteady | null {
  if (coachRead(input).length > 0) {
    return null;
  }
  const up = eachOnce(input).flatMap((lift) => {
    const set = wentUp(lift, input.week_end);
    return set === null ? [] : [{ lift, set }];
  });
  const lead = up.find((u) => u.lift.compound) ?? up[0];
  return lead === undefined
    ? null
    : { exercise_id: lead.lift.exercise_id, set: lead.set, lifts: up.length, cleared: cleared(input, null) };
}
