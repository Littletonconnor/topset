// A lift whose working sets differ (by_set): its sets, reps and target follow
// the heaviest set, so everything that reads one weight per lift reads that one.
import type { Prescription } from "@topset/schema/program.ts";
import type { WeekDose } from "@topset/schema/weekDose.ts";
import type { SetDose } from "@topset/schema/setDose.ts";
import { heaviestSet, setLoads, shiftedSets } from "@topset/training/bySet.ts";
import type { NextTargetResult } from "@topset/training/progression/types.ts";
import type { GymInput, LoadingType } from "@topset/training/types.ts";
import { loadText, num, range } from "./display.ts";
import type { Finding } from "./programNormalize.ts";

/** The slot with sets, reps and target as its heaviest set has them. */
export function ledByHeaviest(slot: Prescription): Prescription {
  const sets = slot.by_set ?? [];
  const top = heaviestSet(sets);
  if (top === null) {
    return slot;
  }
  const { target } = slot;
  const led = { ...slot, sets: sets.length, reps: top.reps };
  if (target.kind === "pct_e1rm" && top.pct !== undefined) {
    return { ...led, target: { ...target, pct: top.pct } };
  }
  return target.kind === "load" && top.load_lb !== undefined
    ? { ...led, target: { ...target, load_lb: top.load_lb } }
    : led;
}

const same = (a: unknown, b: unknown): boolean => JSON.stringify(a) === JSON.stringify(b);

/** What the sets are written from; the max they are a percent of can move without them. */
function written({ sets, reps, scheme, target, by_set }: Prescription) {
  return { sets, reps, scheme, by_set, target: target.kind === "pct_e1rm" ? { ...target, max_lb: null } : target };
}

/** Whether an edit changed the lift's sets, reps or weight. */
export const setsMoved = (before: Prescription, after: Prescription): boolean => !same(written(before), written(after));

/** The slot after an edit: one that changes sets, reps, scheme or weight, and not each set, makes every set the same. */
export function settleSets(before: Prescription, after: Prescription): Prescription {
  const isEverySet = same(before.by_set, after.by_set) && setsMoved(before, after);
  return isEverySet ? { ...after, by_set: null } : ledByHeaviest(after);
}

/** The slot in a ramping program's week: every set moved as far as its heaviest one. */
export function rampedSets(slot: Prescription, week: { readonly pct: number; readonly reps: Prescription["reps"] }) {
  if (slot.by_set === null || slot.target.kind !== "pct_e1rm") {
    return slot.by_set;
  }
  const moreReps = (week.reps?.min ?? 0) - (slot.reps?.min ?? 0);
  return shiftedSets(slot.by_set, week.pct - slot.target.pct, moreReps);
}

const UNIT = { pct_e1rm: "pct", load: "load_lb" } as const;

/** What is wrong with a lift's own sets, or null: each needs a weight of the target's kind, and straight sets. */
export function setMismatch(item: Prescription): { code: string; field: string; message: string } | null {
  if (item.by_set === null) {
    return null;
  }
  const { kind } = item.target;
  if (kind !== "pct_e1rm" && kind !== "load") {
    return {
      code: "by_set_target",
      field: "target",
      message: "by_set needs a pct_e1rm target with pct in each set, or a load target with load_lb in each set.",
    };
  }
  const [unit, other] = kind === "load" ? [UNIT.load, UNIT.pct_e1rm] : [UNIT.pct_e1rm, UNIT.load];
  if (item.by_set.some((set) => set[unit] === undefined || set[other] !== undefined)) {
    return { code: "by_set_weight", field: "by_set", message: `With a ${kind} target, give every set ${unit} alone.` };
  }
  return item.scheme === "straight"
    ? null
    : { code: "by_set_scheme", field: "scheme", message: "by_set already says each set; keep scheme straight." };
}

/** A week's own sets are percents: the app works a weight out from the log, so it can't be written ahead. */
export function weekSetErrors(dose: WeekDose, path: string): Finding[] {
  return (dose.by_set ?? []).some((set) => set.load_lb !== undefined)
    ? [{ code: "load_by_week", path: `${path}.by_set`, message: "A week's by_set takes pct, not load_lb." }]
    : [];
}

type Sets = readonly SetDose[];

/** "200 × 5, 235 × 5, 265 × 5+", with each set's weight as `text` writes it. */
function line(sets: Sets, isAmrapLast: boolean, text: (set: SetDose, at: number) => string): string {
  return sets
    .map((set, at) => `${text(set, at)} × ${range(set.reps)}${isAmrapLast && at === sets.length - 1 ? "+" : ""}`)
    .join(", ");
}

/** "65% × 5, 75% × 5, 85% × 5+" or "200 lb × 5, 235 lb × 5, 265 lb × 5". */
export function setsLine(sets: Sets, isAmrapLast: boolean): string {
  return line(sets, isAmrapLast, (set) => (set.pct === undefined ? loadText(set.load_lb ?? 0) : `${num(set.pct)}%`));
}

/** The next workout's sets, "205 × 5, 240 × 5, 270 × 5+", from the heaviest one's next weight; null without one. */
export function nextSetsLine(
  slot: Prescription,
  result: NextTargetResult,
  kit: { readonly loading_type: LoadingType; readonly gym: GymInput; readonly text: (loadLb: number) => string },
): string | null {
  if (slot.by_set === null || result.load_lb === null) {
    return null;
  }
  const max = slot.target.kind === "pct_e1rm" && result.decision !== "deload" ? slot.target.max_lb : null;
  const loads = setLoads(slot.by_set, { ...kit, top_lb: result.load_lb, max_lb: max });
  return line(slot.by_set, slot.amrap_last, (_, at) => kit.text(loads[at] ?? 0));
}
