// The muscles that stopped getting stronger: what every later answer of the
// coach's read is about.
import { HARDER_LIFTS, HARDER_RPE } from "./checkInHighlights.ts";
import type { CoachAnswer } from "./coachAnswer.ts";
import { readLift } from "./coachInput.ts";
import type { CoachInput, CoachLift, StuckLift } from "./coachInput.ts";
import type { MuscleGroup } from "./muscles.ts";
import { GROUP_TARGETS } from "./periodVolume.ts";

/** A muscle most of whose lifts are stuck, led by the one stuck longest. */
export interface StuckGroup {
  readonly group: MuscleGroup;
  readonly lead: StuckLift;
  readonly lifts: readonly CoachLift[];
}

export function about(stuck: StuckLift): Pick<CoachAnswer, "group" | "exercise_id" | "slot_key" | "set" | "weeks"> {
  const { lift, weeks, set } = stuck;
  return { group: lift.group, exercise_id: lift.exercise_id, slot_key: lift.slot_key, weeks, set };
}

/** The program's lifts, each once however many days have it. */
export function eachOnce(input: CoachInput): CoachLift[] {
  return input.lifts.filter((l, i) => input.lifts.findIndex((o) => o.exercise_id === l.exercise_id) === i);
}

/** Every lift that is stuck on its own, whatever the rest of its muscle does, the longest first. */
export function stuckLifts(input: CoachInput): StuckLift[] {
  return eachOnce(input)
    .filter((l) => l.group === null || !input.waiting.includes(l.group))
    .flatMap((l) => readLift(l, input.week_end).stuck ?? [])
    .toSorted((a, b) => b.weeks - a.weeks);
}

/** Every muscle that is stuck, the ones to bring up first, then the furthest under its range. */
export function stuckGroups(input: CoachInput): StuckGroup[] {
  const once = eachOnce(input);
  const found = input.muscles.flatMap((m): StuckGroup[] => {
    const lifts = once.filter((l) => l.group === m.group);
    const reads = lifts.map((l) => readLift(l, input.week_end)).filter((r) => r.judged);
    const stuck = reads.flatMap((r) => (r.stuck === null ? [] : [r.stuck]));
    const [lead] = stuck.toSorted((a, b) => b.weeks - a.weeks);
    const most = stuck.length * 2 > reads.length;
    return lead !== undefined && most && !input.waiting.includes(m.group) ? [{ group: m.group, lead, lifts }] : [];
  });
  const rank = (g: StuckGroup): number => {
    const sets = input.muscles.find((m) => m.group === g.group)?.sets ?? 0;
    const min = GROUP_TARGETS[g.group].min;
    return (input.focus.includes(g.group) ? 0 : 2) + (min > 0 ? Math.min(1, sets / min) : 1);
  };
  return found.toSorted((a, b) => rank(a) - rank(b));
}

/** How much harder the same weights felt this week, on average; null when they didn't. */
export function feelsHarder(input: CoachInput): number | null {
  const shifts = input.rating_shifts;
  const mean = shifts.reduce((sum, s) => sum + s, 0) / Math.max(1, shifts.length);
  return mean >= HARDER_RPE && shifts.filter((s) => s > 0).length >= HARDER_LIFTS ? mean : null;
}
