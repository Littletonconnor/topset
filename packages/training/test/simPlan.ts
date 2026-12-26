// What each working set of a simulated lift is planned at, as the app fills
// its rows in: the first sets heavier while a small lift moves up one set at
// a time, and one more rep on one set while its reps grow.
import type { FirstSets } from "../src/progression/types.ts";
import type { Range } from "../src/types.ts";
import { liftSet } from "./simLifter.ts";
import type { LiftMemory, SessionContext } from "./simSession.ts";

const FATIGUE_PER_SET = 0.02;

export interface Plan {
  readonly start: number;
  /** The first sets when they go heavier, else null. */
  readonly first: FirstSets | null;
  /** The reps each other set aims for, counted from set 1. */
  readonly reps: (set: number) => Range;
}

/** The top of the range, or more when Topset's reason asks ("Aim for 12"). */
function aim(reps: Range, memory: LiftMemory): number {
  const asked = Number(/Aim for (\d+)/i.exec(memory.next?.because ?? "")?.[1] ?? 0);
  return Math.max(reps.max, asked);
}

/** `start` is today's load, and `planned` the one Topset set: lighter today, every set is the same. */
export function planSets(
  context: SessionContext,
  memory: LiftMemory,
  { start, planned }: { start: number; planned: number | null },
): Plan {
  const range = context.slot.prescription.reps ?? { min: 8, max: 8 };
  const first = start === planned && !context.deload ? (memory.next?.first_sets ?? null) : null;
  const grown = memory.next?.one_more ?? null;
  const last = memory.history[0]?.sets.filter((s) => s.type === "working") ?? [];
  const top = aim(range, memory);
  const reps = (set: number): Range => {
    // Each set matches last time, but the one that goes for one more.
    const more = (last[set]?.reps ?? range.min) + (set === grown ? 1 : 0);
    return { min: range.min, max: grown === null ? top : more };
  };
  return { start, first, reps };
}

/** One set, at the load and reps planned for it, with the lifter a little more tired each time. */
export function liftOnce(context: SessionContext, plan: Pick<FirstSets, "load_lb" | "reps">, set: number) {
  const { persona, slot, random, exercise } = context;
  const attempt = {
    ...plan,
    rpe: slot.prescription.rpe,
    e1rm: context.e1rm * (1 - FATIGUE_PER_SET * set),
    tracking: exercise.tracking,
    bodyweight: persona.bodyweight_lb,
  };
  return liftSet(persona, attempt, random);
}
