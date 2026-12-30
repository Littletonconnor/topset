// A ProgramSpec as sent, made into the days a version stores: every day and
// slot gets its stable key, and every load snaps to what the gym can load.
import type { GymInput } from "@topset/training/types.ts";
import { snapLoad } from "@topset/training/loads.ts";
import type { Prescription, ProgramDay, ProgramSpec } from "@topset/schema/program.ts";
import { exerciseById } from "./catalog.ts";
import { liftGym } from "./liftGym.ts";
import { freeDayKey } from "./programKeys.ts";
import { ledByHeaviest } from "./programSets.ts";

export interface Finding {
  readonly code: string;
  /** Into the spec: "days[1].prescriptions[0].rest_s". */
  readonly path: string;
  readonly message: string;
}

export interface SnappedLoad {
  readonly path: string;
  readonly from_lb: number;
  readonly to_lb: number;
  readonly why: string;
}

export interface NormalizedProgram {
  readonly days: ProgramDay[];
  /** "Push A" → "push-a", "Push A / Bench Press" → "push-a.1". Only keys the server chose. */
  readonly keysAssigned: Record<string, string>;
  readonly loadsSnapped: SnappedLoad[];
  readonly errors: Finding[];
}

type SpecDay = ProgramSpec["days"][number];
type SpecPrescription = SpecDay["prescriptions"][number];

const WHY: Record<string, string> = {
  barbell: "The bar and plates in your gym load in these steps.",
  dumbbell: "Dumbbells go in the rack's steps.",
  machine: "The stack moves in these steps.",
  cable: "The stack moves in these steps.",
  bodyweight: "Added load goes in the smallest plate.",
};

/** Every set of a lift whose sets differ goes to what the gym can load; its target follows the heaviest. */
function snapSets(prescription: Prescription, gym: GymInput): Prescription {
  const exercise = exerciseById(prescription.exercise_id);
  if (prescription.by_set === null || exercise === undefined) {
    return prescription;
  }
  const to = { loadingType: exercise.loading_type, gym: liftGym(exercise.id, gym) };
  const bySet = prescription.by_set.map((set) =>
    set.load_lb === undefined ? set : { ...set, load_lb: snapLoad(set.load_lb, to) },
  );
  return ledByHeaviest({ ...prescription, by_set: bySet });
}

function snapTarget(prescription: Prescription, gym: GymInput, path: string): SnappedLoad | null {
  const exercise = exerciseById(prescription.exercise_id);
  if (prescription.target.kind !== "load" || exercise === undefined) {
    return null;
  }
  const from = prescription.target.load_lb;
  const to = snapLoad(from, { loadingType: exercise.loading_type, gym: liftGym(exercise.id, gym) });
  if (to === from) {
    return null;
  }
  prescription.target = { kind: "load", load_lb: to };
  return { path, from_lb: from, to_lb: to, why: WHY[exercise.loading_type] ?? "Snapped to a loadable weight." };
}

interface DayContext {
  readonly index: number;
  readonly dayKey: string;
  readonly usedSlots: Set<string>;
  readonly out: NormalizedProgram;
}

function slotFor(spec: SpecPrescription, j: number, context: DayContext): string {
  if (spec.slot_key !== undefined) {
    if (!spec.slot_key.startsWith(`${context.dayKey}.`)) {
      const path = `days[${context.index}].prescriptions[${j}].slot_key`;
      context.out.errors.push({
        code: "invalid_key",
        path,
        message: `Slot key ${spec.slot_key} is not in day ${context.dayKey}.`,
      });
    }
    return spec.slot_key;
  }
  let n = j + 1;
  while (context.usedSlots.has(`${context.dayKey}.${n}`)) {
    n += 1;
  }
  return `${context.dayKey}.${n}`;
}

/** Keys the sender chose, so keys the server picks never land on them. Duplicates are errors. */
function explicitKeys(spec: ProgramSpec, errors: Finding[]): { days: Set<string>; slots: Set<string> } {
  const days = new Set<string>();
  const slots = new Set<string>();
  const claim = (taken: Set<string>, key: string | undefined, path: string): void => {
    if (key === undefined) {
      return;
    }
    if (taken.has(key)) {
      errors.push({ code: "invalid_key", path, message: `Key ${key} is used twice.` });
    }
    taken.add(key);
  };
  for (const [i, day] of spec.days.entries()) {
    claim(days, day.day_key, `days[${i}].day_key`);
    for (const [j, item] of day.prescriptions.entries()) {
      claim(slots, item.slot_key, `days[${i}].prescriptions[${j}].slot_key`);
    }
  }
  return { days, slots };
}

function normalizeDay(spec: SpecDay, context: DayContext, gym: GymInput): ProgramDay {
  const prescriptions = spec.prescriptions.map((item, j) => {
    const slotKey = slotFor(item, j, context);
    context.usedSlots.add(slotKey);
    const prescription = ledByHeaviest({ ...item, slot_key: slotKey });
    if (item.slot_key === undefined) {
      const name = exerciseById(item.exercise_id)?.name ?? item.exercise_id;
      context.out.keysAssigned[`${spec.name} / ${name}`] = slotKey;
    }
    const snapped = snapTarget(prescription, gym, `days[${context.index}].prescriptions[${j}]`);
    if (snapped !== null) {
      context.out.loadsSnapped.push(snapped);
    }
    return snapSets(prescription, gym);
  });
  return { day_key: context.dayKey, name: spec.name, weekday: spec.weekday, prescriptions };
}

/** Keys every day and slot and snaps every load. Key clashes come back in errors. */
export function normalizeProgram(spec: ProgramSpec, gym: GymInput): NormalizedProgram {
  const out: NormalizedProgram = { days: [], keysAssigned: {}, loadsSnapped: [], errors: [] };
  const used = explicitKeys(spec, out.errors);
  for (const [index, day] of spec.days.entries()) {
    const dayKey = day.day_key ?? freeDayKey(day.name, used.days);
    if (day.day_key === undefined) {
      out.keysAssigned[day.name] = dayKey;
    }
    used.days.add(dayKey);
    const normalized = normalizeDay(day, { index, dayKey, usedSlots: used.slots, out }, gym);
    out.days.push(spec.schedule === "any_days" ? { ...normalized, weekday: null } : normalized);
  }
  return out;
}
