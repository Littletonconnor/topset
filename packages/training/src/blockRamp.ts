// A block that ramps: effort climbs about a point from the first week of an
// accumulation run to its last, and a muscle gains a set a week while every
// exercise for it meets its target, up to a weekly cap. Deload weeks reset
// the run. Pure: the API and the app pass the weeks and what was met.
import type { Range, SetInput } from "./types.ts";

/** How far a slot's RPE climbs over a run, by kind of lift. */
export function rampPoints(lift: RampLift): number {
  if (lift.mechanic === "isolation" || lift.loading_type === "barbell") {
    return 1;
  }
  return 2;
}

/** The highest RPE a ramp reaches: 10 only on isolation and machine work. */
export function rampCap(lift: RampLift): number {
  return lift.mechanic === "isolation" || lift.loading_type === "machine" ? 10 : 9;
}

export interface RampLift {
  readonly mechanic: "compound" | "isolation";
  readonly loading_type: string;
}

export interface RampWeek {
  /** 1-based block week. */
  readonly week: number;
  readonly weeks: number;
  readonly deloads: readonly number[];
}

/** Where `week` sits in its run of training weeks between deloads: index from 0, and the run's length. */
export function runOf(at: RampWeek): { readonly index: number; readonly length: number } | null {
  const deload = new Set(at.deloads);
  if (deload.has(at.week) || at.week < 1 || at.week > at.weeks) {
    return null;
  }
  let start = at.week;
  while (start > 1 && !deload.has(start - 1)) {
    start -= 1;
  }
  let end = at.week;
  while (end < at.weeks && !deload.has(end + 1)) {
    end += 1;
  }
  return { index: at.week - start, length: end - start + 1 };
}

/** The slot's RPE range for this week: shifted up with the run, capped, never below where it started. */
export function rampedRpe(rpe: Range, lift: RampLift, at: RampWeek): Range {
  const run = runOf(at);
  if (run === null || run.length < 2) {
    return rpe;
  }
  const shift = Math.round((rampPoints(lift) * run.index) / (run.length - 1));
  const cap = Math.max(rampCap(lift), rpe.max);
  const max = Math.min(cap, rpe.max + shift);
  return { min: Math.min(max, rpe.min + shift), max };
}

/** A slot's week met its target: every working set reached the bottom of the reps, no harder than the top RPE. */
export function metTarget(
  target: { readonly reps: Range | null; readonly rpe: Range | null },
  sets: readonly SetInput[],
): boolean {
  const work = sets.filter((set) => set.type !== "warmup");
  if (work.length === 0) {
    return false;
  }
  return work.every(
    (set) =>
      (target.reps === null || (set.reps ?? 0) >= target.reps.min) &&
      (target.rpe === null || set.rpe === null || set.rpe <= target.rpe.max),
  );
}

export interface RampSlot {
  readonly slot_key: string;
  readonly sets: number;
  readonly primary: readonly string[];
  readonly secondary: readonly string[];
  /** A lift written as a percent keeps its sets: its weight is what climbs. */
  readonly fixed?: boolean;
}

export interface SetRampInput {
  /** Every slot in the program, in day order. */
  readonly slots: readonly RampSlot[];
  /** For each earlier week of the run, oldest first: the slots that met their target. */
  readonly met: readonly (readonly string[])[];
  /** Fractional sets per muscle per week the ramp stops at. */
  readonly cap: number;
}

/** A slot holds at most this many sets, as the program schema allows. */
const SLOT_MAX = 10;
const SECONDARY_CREDIT = 0.5;

function weeklySets(slots: readonly RampSlot[], extra: ReadonlyMap<string, number>): Map<string, number> {
  const total = new Map<string, number>();
  for (const slot of slots) {
    const sets = slot.sets + (extra.get(slot.slot_key) ?? 0);
    for (const muscle of slot.primary) {
      total.set(muscle, (total.get(muscle) ?? 0) + sets);
    }
    for (const muscle of slot.secondary) {
      total.set(muscle, (total.get(muscle) ?? 0) + sets * SECONDARY_CREDIT);
    }
  }
  return total;
}

function fits(slot: RampSlot, totals: ReadonlyMap<string, number>, cap: number): boolean {
  return (
    slot.primary.every((muscle) => (totals.get(muscle) ?? 0) + 1 <= cap) &&
    slot.secondary.every((muscle) => (totals.get(muscle) ?? 0) + SECONDARY_CREDIT <= cap)
  );
}

/** The slot that takes a muscle's next set: fewest added so far, then program order. */
function slotFor(muscle: string, input: SetRampInput, extra: ReadonlyMap<string, number>): RampSlot | null {
  const totals = weeklySets(input.slots, extra);
  const open = input.slots.filter(
    (slot) =>
      slot.primary.includes(muscle) &&
      slot.fixed !== true &&
      slot.sets + (extra.get(slot.slot_key) ?? 0) < SLOT_MAX &&
      fits(slot, totals, input.cap),
  );
  let best: RampSlot | null = null;
  for (const slot of open) {
    if (best === null || (extra.get(slot.slot_key) ?? 0) < (extra.get(best.slot_key) ?? 0)) {
      best = slot;
    }
  }
  return best;
}

/** Muscles whose every slot met its target that week, in first-seen order. */
function musclesMet(slots: readonly RampSlot[], met: readonly string[]): string[] {
  const done = new Set(met);
  const muscles = [...new Set(slots.flatMap((slot) => slot.primary))];
  return muscles.filter((muscle) =>
    slots.filter((slot) => slot.primary.includes(muscle)).every((slot) => done.has(slot.slot_key)),
  );
}

/** One earlier week: each muscle that met its targets gains a set, once. */
function growWeek(input: SetRampInput, met: readonly string[], extra: Map<string, number>): void {
  const grown = new Set<string>();
  for (const muscle of musclesMet(input.slots, met)) {
    const slot = grown.has(muscle) ? null : slotFor(muscle, input, extra);
    if (slot === null) {
      continue;
    }
    extra.set(slot.slot_key, (extra.get(slot.slot_key) ?? 0) + 1);
    for (const each of slot.primary) {
      grown.add(each);
    }
  }
}

/** Sets to add to each slot this week. A muscle gains at most one a week, and only below the cap. */
export function setRamp(input: SetRampInput): Map<string, number> {
  const extra = new Map<string, number>();
  for (const met of input.met) {
    growWeek(input, met, extra);
  }
  return extra;
}
