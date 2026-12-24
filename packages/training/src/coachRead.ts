// The coach's read of a finished week: the one thing holding the lifter back
// most. It rules causes out in the order a coach does. A lift that a limit
// points away from, a wanted muscle nothing trains, eating, effort, rest and
// tiredness all come before more sets, because extra sets fix none of them.
// Then comes a job no lift does, first of all for a muscle to bring up.
// Answers carry ids and numbers, never words. Worked in the same order in Swift.
import { VOLUME_STEP } from "./blockVolume.ts";
import { HARDER_LIFTS, HARDER_RPE } from "./checkInHighlights.ts";
import { EMPTY } from "./coachAnswer.ts";
import type { CoachAnswer, CoachCleared, Draft } from "./coachAnswer.ts";
import { gaps } from "./coachGaps.ts";
import { readLift } from "./coachInput.ts";
import type { CoachInput, CoachLift, StuckLift } from "./coachInput.ts";
import type { MuscleGroup } from "./muscles.ts";
import { GROUP_TARGETS } from "./periodVolume.ts";
import { median } from "./progression/effortRoom.ts";

/** Weight falling this share of body weight over 4 weeks is too fast to build muscle on. */
export const FALLING_SHARE = 0.01;
/** Gaining this share of body weight a week builds muscle with little fat. */
export const GAIN_SHARE = 0.0025;
/** Rated sets, or rests, needed before either is judged. */
export const MIN_READS = 4;
/** A set at this RPE or under stopped with 4 or more reps left. */
export const EASY_RPE = 6;
/** Reps left, at the median, that still count as hard. */
const HARD_LEFT = 3;
/** Under two minutes costs a compound lift reps on its next set. */
export const SHORT_REST_S = 120;
export const FULL_REST_S = 180;
/** The most sets a week one answer adds to a muscle under its range. */
export const MOST_ADDED = 4;
/** A lift stuck this long at enough sets gets another lift in its place. */
export const NEW_LIFT_WEEKS = 5;

/** A muscle most of whose lifts are stuck, led by the one stuck longest. */
interface StuckGroup {
  readonly group: MuscleGroup;
  readonly lead: StuckLift;
  readonly lifts: readonly CoachLift[];
}

function about(stuck: StuckLift): Pick<CoachAnswer, "group" | "exercise_id" | "slot_key" | "set" | "weeks"> {
  const { lift, weeks, set } = stuck;
  return { group: lift.group, exercise_id: lift.exercise_id, slot_key: lift.slot_key, weeks, set };
}

/** Every muscle that is stuck, the ones to bring up first, then the furthest under its range. */
function stuckGroups(input: CoachInput): StuckGroup[] {
  const once = input.lifts.filter((l, i) => input.lifts.findIndex((o) => o.exercise_id === l.exercise_id) === i);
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

/** Weight falling on a lifter who wants muscle and didn't mean to lose it. */
function underfed(input: CoachInput): boolean {
  const { weight } = input;
  const wants = input.goal === "muscle" && !input.losing_on_purpose;
  return wants && weight !== null && weight.change_lb <= -FALLING_SHARE * weight.now_lb;
}

function eating(input: CoachInput, stuck: readonly StuckGroup[]): Draft[] {
  const [first] = stuck;
  if (first === undefined || input.weight === null || !underfed(input)) {
    return [];
  }
  const gain = Math.max(0.5, Math.round(input.weight.now_lb * GAIN_SHARE * 2) / 2);
  const from = tenth(input.weight.change_lb / 4);
  return [{ kind: "losing_weight", key: "losing_weight", ...about(first.lead), from, to: gain }];
}

function effort(stuck: readonly StuckGroup[]): Draft[] {
  return stuck.flatMap((g): Draft[] => {
    const rpes = g.lifts.flatMap((l) => l.rpes);
    const early = rpes.filter((rpe) => rpe <= EASY_RPE).length;
    if (rpes.length < MIN_READS || early * 2 < rpes.length || !g.lifts.some((l) => l.easy)) {
      return [];
    }
    const from = Math.round(10 - median(rpes));
    return [{ kind: "stopping_early", key: `stopping_early:${g.group}`, ...about(g.lead), from }];
  });
}

function rest(stuck: readonly StuckGroup[]): Draft[] {
  return stuck.flatMap((g): Draft[] => {
    const { lift } = g.lead;
    const taken = restOf(lift);
    return taken !== null && taken < SHORT_REST_S
      ? [{ kind: "short_rest", key: `short_rest:${lift.exercise_id}`, ...about(g.lead), from: taken, to: FULL_REST_S }]
      : [];
  });
}

/** The median rest of a compound lift, to 5 seconds; null for the rest, or with too few to say. */
function restOf(lift: CoachLift): number | null {
  return lift.compound && lift.rests_s.length >= MIN_READS ? Math.round(median(lift.rests_s) / 5) * 5 : null;
}

function tired(input: CoachInput): Draft[] {
  const shifts = input.rating_shifts;
  const mean = shifts.reduce((sum, s) => sum + s, 0) / Math.max(1, shifts.length);
  const agree = shifts.filter((s) => s > 0).length >= HARDER_LIFTS;
  return mean >= HARDER_RPE && agree && input.weeks_left > 0
    ? [{ kind: "tired", key: "tired", from: Math.round(mean) }]
    : [];
}

/** More sets for a stuck muscle with room for them; past that, or stuck for long, another lift. */
function work(input: CoachInput, stuck: readonly StuckGroup[]): Draft[] {
  return stuck.flatMap((g): Draft[] => {
    const muscle = input.muscles.find((m) => m.group === g.group);
    if (muscle === undefined || muscle.answer === "remove") {
      return [];
    }
    const band = GROUP_TARGETS[g.group];
    const short = input.goal === "strength" ? 0 : Math.min(MOST_ADDED, Math.ceil(band.min - muscle.sets));
    const to = muscle.sets + Math.max(VOLUME_STEP, short);
    if (to <= band.max && (short > 0 || g.lead.weeks < NEW_LIFT_WEEKS)) {
      return [{ kind: "more_sets", key: `more_sets:${g.group}`, ...about(g.lead), from: muscle.sets, to }];
    }
    return [{ kind: "new_lift", key: `new_lift:${g.lead.lift.exercise_id}`, ...about(g.lead) }];
  });
}

/** Reps left at the end of most sets, when they are hard enough. */
function leftOf(lifts: readonly CoachLift[]): number | null {
  const rpes = lifts.flatMap((l) => l.rpes);
  const left = Math.round(10 - median(rpes));
  return rpes.length >= MIN_READS && left <= HARD_LEFT ? left : null;
}

function cleared(input: CoachInput, answer: Draft): CoachCleared {
  const group = answer.group ?? null;
  const lift = input.lifts.find((l) => l.exercise_id === answer.exercise_id);
  const taken = lift === undefined ? null : restOf(lift);
  const fed = input.goal === "muscle" && !underfed(input);
  return {
    left: leftOf(input.lifts.filter((l) => group === null || l.group === group)),
    rest_s: taken !== null && taken >= SHORT_REST_S ? taken : null,
    weight_lb_week: fed && input.weight !== null ? tenth(input.weight.change_lb / 4) : null,
  };
}

/** A tenth, half away from zero. */
function tenth(value: number): number {
  const size = Math.round(Math.abs(value) * 10) / 10;
  return value < 0 && size > 0 ? -size : size;
}

/** Every cause found, the first one the answer. The caller moves to the next when it has no fix to offer. */
export function coachRead(input: CoachInput): readonly CoachAnswer[] {
  const stuck = stuckGroups(input);
  // Less food means less to build with: holding steady is the win, so extra work waits.
  const cutting = input.losing_on_purpose || underfed(input);
  const drafts: Draft[] = [
    ...input.limits.map((l): Draft => ({
      kind: "limit",
      key: `limit:${l.exercise_id}`,
      exercise_id: l.exercise_id,
      slot_key: l.slot_key,
      area: l.area,
    })),
    ...input.missed.map((muscle): Draft => ({ kind: "missed", key: `missed:${muscle}`, muscle })),
    ...(cutting ? [] : gaps(input, true)),
    ...eating(input, stuck),
    ...effort(stuck),
    ...rest(stuck),
    ...tired(input),
    ...(cutting ? [] : work(input, stuck)),
    ...(cutting ? [] : gaps(input, false)),
  ];
  const answers: CoachAnswer[] = [];
  for (const draft of drafts) {
    if (!input.declined.includes(draft.key)) {
      answers.push({ ...EMPTY, ...draft, cleared: cleared(input, draft) });
    }
  }
  return answers;
}
