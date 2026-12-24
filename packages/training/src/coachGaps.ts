// The part of the coach's read that looks at the program rather than the log:
// a job no lift in it does. Worked in the same order in Swift.
import type { Draft } from "./coachAnswer.ts";
import type { CoachInput } from "./coachInput.ts";
import { JOB_GROUP } from "./muscleJobs.ts";
import { GROUP_OF } from "./muscles.ts";

/** Turned down for this many jobs, the lifter likes the program as it is. */
export const GAPS_TURNED_DOWN = 2;

/** Jobs no lift does, for the muscles to bring up or for the rest. A new lift needs weeks left to pay off. */
export function gaps(input: CoachInput, focused: boolean): Draft[] {
  const no = input.declined.filter((key) => key.startsWith("gap:")).length;
  if (input.goal !== "muscle" || input.weeks_left <= 0 || no >= GAPS_TURNED_DOWN) {
    return [];
  }
  // A muscle nothing trains at all is its own answer.
  const taken = new Set([...input.waiting, ...input.missed.map((m) => GROUP_OF[m])]);
  return input.gaps
    .filter((job) => !taken.has(JOB_GROUP[job]) && input.focus.includes(JOB_GROUP[job]) === focused)
    .map((job): Draft => ({ kind: "gap", key: `gap:${job}`, job, group: JOB_GROUP[job] }));
}
