// A lift in one week of its program. A lift whose weeks the program writes out
// (by_week) runs that week's numbers; any other runs as written, or as the
// ramp works out.
import type { Prescription, ProgramDay } from "@topset/schema/program.ts";
import type { WeekDose } from "@topset/schema/weekDose.ts";
import type { RampedSlot } from "@topset/training/rampPlan.ts";
import { rampedSlot } from "./programRamp.ts";
import { ledByHeaviest, setsMoved } from "./programSets.ts";

/** A week's own sets, else the slot's, unless the week makes every set the same. */
function setsIn(slot: Prescription, { by_set, sets, reps, pct }: WeekDose): Prescription["by_set"] {
  const isEverySet = [sets, reps, pct].some((own) => own !== undefined);
  return by_set ?? (isEverySet ? null : slot.by_set);
}

/** The prescription with one week's own numbers over it. */
export function dosed(slot: Prescription, dose: WeekDose): Prescription {
  const { target } = slot;
  return ledByHeaviest({
    ...slot,
    by_set: setsIn(slot, dose),
    sets: dose.sets ?? slot.sets,
    reps: dose.reps ?? slot.reps,
    rpe: dose.rpe ?? slot.rpe,
    amrap_last: dose.amrap_last ?? slot.amrap_last,
    target: target.kind === "pct_e1rm" ? { ...target, pct: dose.pct ?? target.pct } : target,
  });
}

/** The slot as the program writes it for a week. */
export function writtenSlot(slot: Prescription, week: number | null): Prescription {
  const dose = slot.by_week?.find((entry) => entry.week === week);
  return dose === undefined ? slot : dosed(slot, dose);
}

/** The day as the program writes it for a week. */
export function writtenDay(day: ProgramDay, week: number | null): ProgramDay {
  return { ...day, prescriptions: day.prescriptions.map((slot) => writtenSlot(slot, week)) };
}

/** The slot as a week runs it: the ramp moves only lifts whose weeks aren't written out. */
export function slotInWeek(
  slot: Prescription,
  at: { readonly week: number | null; readonly ramped: ReadonlyMap<string, RampedSlot> | null },
): Prescription {
  return (slot.by_week ?? []).length > 0 ? writtenSlot(slot, at.week) : rampedSlot(slot, at.ramped);
}

const same = (a: unknown, b: unknown): boolean => JSON.stringify(a) === JSON.stringify(b);
const percentOf = (slot: Prescription): number | null => (slot.target.kind === "pct_e1rm" ? slot.target.pct : null);

type Moved = (before: Prescription, after: Prescription) => boolean;

const setBySet: Moved = (before, after) => !same(before.by_set, after.by_set);

/** Whether an edit moved each field a week can have of its own. A lift now done set by set moves its sets, reps and percent. */
const MOVED: Readonly<Record<string, Moved>> = {
  sets: (before, after) => setBySet(before, after) || before.sets !== after.sets,
  reps: (before, after) => setBySet(before, after) || !same(before.reps, after.reps),
  rpe: (before, after) => !same(before.rpe, after.rpe),
  amrap_last: (before, after) => before.amrap_last !== after.amrap_last,
  pct: (before, after) =>
    setBySet(before, after) || percentOf(after) === null || percentOf(before) !== percentOf(after),
  by_set: setsMoved,
};

/**
 * The slot after an edit. What the edit changed holds in every week, so the
 * written weeks lose that field, and a week left with nothing of its own goes.
 */
export function settleWeeks(before: Prescription, after: Prescription): Prescription {
  if ((after.by_week ?? []).length === 0) {
    return { ...after, by_week: null };
  }
  const weeks = (after.by_week ?? []).flatMap(({ week, ...dose }): WeekDose[] => {
    const own = Object.fromEntries(
      Object.entries(dose).filter(([field, value]) => value !== undefined && MOVED[field]?.(before, after) === false),
    );
    return Object.keys(own).length === 0 ? [] : [{ week, ...own }];
  });
  return { ...after, by_week: weeks.length === 0 ? null : weeks };
}
