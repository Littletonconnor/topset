// What the coach's read is worked out from: each lift's sessions, effort and
// rest, each muscle's weekly sets, body weight, sleep, cardio and the lifter's
// limits. All of it comes from what the lifter logged; a number they never logged is null or
// empty, and the read says nothing about it.
import type { GoalSet } from "./blockGoals.ts";
import type { CheckInMuscle } from "./checkInInput.ts";
import type { MuscleJob } from "./muscleJobs.ts";
import type { Muscle, MuscleGroup } from "./muscles.ts";
import { addDays, daysBetween } from "./weeks.ts";

/** A lift's best session, as its estimated max and the set it came from. */
export interface CoachPoint {
  readonly local_date: string;
  readonly e1rm_lb: number;
  readonly set: GoalSet;
}

/** One of the program's lifts. */
export interface CoachLift {
  readonly slot_key: string;
  readonly exercise_id: string;
  readonly group: MuscleGroup | null;
  readonly compound: boolean;
  /** Sessions in any order, lighter weeks left out. */
  readonly points: readonly CoachPoint[];
  /** RPE of each rated working set in the last two weeks. */
  readonly rpes: readonly number[];
  /** Seconds between one working set and the next, over the same two weeks. */
  readonly rests_s: readonly number[];
  /** The program lets its sets stop with 3 or more left, so it can ask for more. */
  readonly easy: boolean;
}

export interface CoachLimit {
  readonly slot_key: string;
  readonly exercise_id: string;
  /** The lifter's own words: "Left shoulder". */
  readonly area: string;
}

export interface CoachWeight {
  readonly now_lb: number;
  /** The 7-day average against the one 4 weeks before. */
  readonly change_lb: number;
}

/** One night's sleep, by the day the lifter woke up. */
export interface CoachNight {
  readonly local_date: string;
  readonly minutes: number;
}

/** One piece of cardio, walks aside. */
export interface CoachCardio {
  readonly local_date: string;
  /** Its distance or its time: the same measure for every one. */
  readonly amount: number;
}

export interface CoachInput {
  readonly goal: "strength" | "muscle" | "general";
  /** The finished week's last day. */
  readonly week_end: string;
  /** Lifts in the program that a limit points away from. */
  readonly limits: readonly CoachLimit[];
  /** Muscles the lifter wants to bring up that no lift trains directly. */
  readonly missed: readonly Muscle[];
  /** Jobs no lift in the program does, most useful first; empty for a program that leaves them out on purpose. */
  readonly gaps: readonly MuscleJob[];
  /** Groups the lifter wants to bring up. */
  readonly focus: readonly MuscleGroup[];
  readonly weight: CoachWeight | null;
  readonly losing_on_purpose: boolean;
  /** Nights and cardio of the last six weeks, in any order; empty when nothing recorded them. */
  readonly nights: readonly CoachNight[];
  readonly cardio: readonly CoachCardio[];
  readonly lifts: readonly CoachLift[];
  readonly muscles: readonly CheckInMuscle[];
  /** Per lift, this week's rating minus the rating at the same load × reps before. */
  readonly rating_shifts: readonly number[];
  /** Training weeks left after this one. */
  readonly weeks_left: number;
  /** Groups given a fix in the last two weeks: it gets time to work first. */
  readonly waiting: readonly MuscleGroup[];
  /** Keys the lifter turned down for good. */
  readonly declined: readonly string[];
}

/** How far back a lift's best is looked for. */
export const STUCK_WINDOW_DAYS = 42;
/** Weeks without a new best before a lift is stuck. */
export const STUCK_WEEKS = 3;
/** A lift needs this many sessions in the window, and its last this recent. */
const STUCK_SESSIONS = 3;
const RECENT_DAYS = 14;
/** Estimated maxes this close count as the same. */
export const SAME_LB = 0.05;

export interface StuckLift {
  readonly lift: CoachLift;
  readonly weeks: number;
  /** The set nothing since has beaten. */
  readonly set: GoalSet;
}

/** The window's sessions, oldest first; empty when there are too few to judge the lift. */
function windowed(lift: CoachLift, weekEnd: string): CoachPoint[] {
  const from = addDays(weekEnd, -STUCK_WINDOW_DAYS);
  const points = lift.points
    .filter((p) => p.local_date > from && p.local_date <= weekEnd)
    .toSorted((a, b) => a.local_date.localeCompare(b.local_date));
  const last = points.at(-1);
  const judged = last !== undefined && points.length >= STUCK_SESSIONS;
  return judged && daysBetween(last.local_date, weekEnd) < RECENT_DAYS ? points : [];
}

/** Whether a lift has enough sessions to judge, and how it is stuck if it is. */
export function readLift(lift: CoachLift, weekEnd: string): { judged: boolean; stuck: StuckLift | null } {
  const points = windowed(lift, weekEnd);
  const last = points.at(-1);
  const top = Math.max(...points.map((p) => p.e1rm_lb));
  const best = points.find((p) => p.e1rm_lb >= top - SAME_LB);
  if (last === undefined || best === undefined) {
    return { judged: false, stuck: null };
  }
  // The week the best was set counts: three Mondays at the same weight are three weeks.
  const weeks = Math.floor(daysBetween(best.local_date, last.local_date) / 7) + 1;
  return { judged: true, stuck: weeks >= STUCK_WEEKS ? { lift, weeks, set: best.set } : null };
}
