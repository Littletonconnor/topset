// Applies an AI's ChangeOps to a program version's content and records, for
// each op, the diff item the review card draws. Ops address days and slots by
// their stable keys, so an op that names a key the version lacks fails with a
// fix the model can act on.
import type { DiffItem } from "@topset/schema/audit.ts";
import type { ChangeOp } from "@topset/schema/changes.ts";
import { Prescription } from "@topset/schema/program.ts";
import type { Deload, ProgramDay, ProgressionRule, Schedule } from "@topset/schema/program.ts";
import type { z } from "zod";
import { exerciseById, unknownExercise } from "./catalog.ts";
import type { CatalogRow } from "./catalog.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { nextSlotKey, slotKeysOf } from "./programKeys.ts";
import { exerciseName, prescriptionLine, weeksSpan } from "./programDisplay.ts";

export interface PlanState {
  days: ProgramDay[];
  weeks: number;
  deload: Deload | null;
  ramp: boolean;
  schedule: Schedule;
  progression: ProgressionRule;
}

type Item = z.infer<typeof DiffItem>;

export interface Context {
  readonly state: PlanState;
  readonly items: Item[];
  /** The first week the change governs. */
  readonly fromWeek: number;
  readonly index: number;
}

export type Op<K extends ChangeOp["op"]> = Extract<ChangeOp, { op: K }>;
export type Handler<K extends ChangeOp["op"]> = (op: Op<K>, context: Context) => Failure | null;

function badKey(context: Context, key: string, what: "slot" | "day"): Failure {
  return failure(
    "invalid_input",
    {
      message: `changes[${context.index}]: no ${what} with key "${key}" in this version.`,
      fix: "Use the keys get_program returns for the current version.",
    },
    { path: `changes[${context.index}]` },
  );
}

function findSlot(state: PlanState, slotKey: string): { day: ProgramDay; at: number } | null {
  for (const day of state.days) {
    const at = day.prescriptions.findIndex((item) => item.slot_key === slotKey);
    if (at >= 0) {
      return { day, at };
    }
  }
  return null;
}

const where = (day: ProgramDay, context: Context): string =>
  `${day.name} · ${weeksSpan(context.fromWeek, context.state.weeks)}`;

interface SlotEdit {
  readonly slotKey: string;
  readonly kind: "swapped" | "updated";
  /** The prescription with the op's fields over it; checked against the Prescription schema. */
  readonly patch: (item: Prescription) => unknown;
}

function replaceSlot(context: Context, edit: SlotEdit): Failure | null {
  const found = findSlot(context.state, edit.slotKey);
  const item = found?.day.prescriptions[found.at];
  if (found === null || item === undefined) {
    return badKey(context, edit.slotKey, "slot");
  }
  const next = Prescription.safeParse(edit.patch(item));
  if (!next.success) {
    return failure(
      "invalid_input",
      {
        message: `changes[${context.index}]: the changed ${exerciseName(item.exercise_id)} is not a valid prescription.`,
        fix: "Send fields that fit together, as validate_program describes.",
      },
      { issues: next.error.issues.map((issue) => ({ path: issue.path.join("."), message: issue.message })) },
    );
  }
  found.day.prescriptions[found.at] = next.data;
  context.items.push({
    kind: edit.kind,
    where: where(found.day, context),
    slot_key: edit.slotKey,
    from: prescriptionLine(item),
    to: prescriptionLine(next.data),
  });
  return null;
}

/** Targets that name one exercise's weight: a load, bodyweight or an assist means nothing on another lift. */
const EXERCISE_BOUND: ReadonlySet<Prescription["target"]["kind"]> = new Set(["load", "bodyweight", "assisted"]);

/**
 * The target a swapped-in exercise starts from when the op gives none. A load
 * never carries across lifts (a 165 lb barbell row is no dumbbell row): the new
 * lift starts on RPE, or bodyweight when it is logged in reps alone, and the
 * app finds its weight.
 */
function carriedTarget(target: Prescription["target"], tracking: CatalogRow["tracking"]): Prescription["target"] {
  if (!EXERCISE_BOUND.has(target.kind)) {
    return target;
  }
  return tracking === "reps" ? { kind: "bodyweight", added_lb: null } : { kind: "rpe" };
}

export const swapExercise: Handler<"swap_exercise"> = (op, context) => {
  const exercise = exerciseById(op.exercise_id);
  if (exercise === undefined) {
    return unknownExercise(op.exercise_id);
  }
  return replaceSlot(context, {
    slotKey: op.slot_key,
    kind: "swapped",
    patch: (item) => ({
      ...item,
      target: carriedTarget(item.target, exercise.tracking),
      ...op.with,
      exercise_id: op.exercise_id,
    }),
  });
};

export const updatePrescription: Handler<"update_prescription"> = (op, context) =>
  replaceSlot(context, { slotKey: op.slot_key, kind: "updated", patch: (item) => ({ ...item, ...op.set }) });

export const addExercise: Handler<"add_exercise"> = (op, context) => {
  const day = context.state.days.find((d) => d.day_key === op.day_key);
  if (day === undefined) {
    return badKey(context, op.day_key, "day");
  }
  if (exerciseById(op.prescription.exercise_id) === undefined) {
    return unknownExercise(op.prescription.exercise_id);
  }
  const after =
    op.after_slot_key === null ? -1 : day.prescriptions.findIndex((item) => item.slot_key === op.after_slot_key);
  if (op.after_slot_key !== null && after < 0) {
    return badKey(context, op.after_slot_key, "slot");
  }
  const added: Prescription = { ...op.prescription, slot_key: nextSlotKey(day, slotKeysOf(context.state.days)) };
  day.prescriptions.splice(after + 1, 0, added);
  context.items.push({
    kind: "added",
    where: where(day, context),
    slot_key: added.slot_key,
    from: null,
    to: prescriptionLine(added),
  });
  return null;
};

export const removeExercise: Handler<"remove_exercise"> = (op, context) => {
  const found = findSlot(context.state, op.slot_key);
  const item = found?.day.prescriptions[found.at];
  if (found === null || item === undefined) {
    return badKey(context, op.slot_key, "slot");
  }
  found.day.prescriptions.splice(found.at, 1);
  context.items.push({
    kind: "removed",
    where: where(found.day, context),
    slot_key: op.slot_key,
    from: prescriptionLine(item),
    to: null,
  });
  return null;
};

export const reorder: Handler<"reorder"> = (op, context) => {
  const day = context.state.days.find((d) => d.day_key === op.day_key);
  if (day === undefined) {
    return badKey(context, op.day_key, "day");
  }
  const current = day.prescriptions.map((item) => item.slot_key);
  if (op.slot_keys.length !== current.length || !op.slot_keys.every((key) => current.includes(key))) {
    return failure("invalid_input", {
      message: `changes[${context.index}]: slot_keys must list every slot of ${day.name} once.`,
      fix: `Send all of: ${current.join(", ")}.`,
    });
  }
  const names = (keys: readonly string[]) =>
    keys.map((key) => exerciseName(day.prescriptions.find((p) => p.slot_key === key)?.exercise_id ?? key)).join(", ");
  const from = names(current);
  day.prescriptions = op.slot_keys.flatMap((key) => day.prescriptions.filter((item) => item.slot_key === key));
  context.items.push({
    kind: "reordered",
    where: where(day, context),
    slot_key: null,
    from: from.slice(0, 140),
    to: names(op.slot_keys).slice(0, 140),
  });
  return null;
};
