// A lift from a missed day joining another one for a week.
import type { DiffItem } from "@topset/schema/audit.ts";
import type { AdjustOp } from "@topset/schema/changes.ts";
import type { ProgramDay } from "@topset/schema/program.ts";
import type { z } from "zod";
import { plural } from "./display.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { exerciseName } from "./programDisplay.ts";

type Item = z.infer<typeof DiffItem>;
type AddFromDay = Extract<AdjustOp, { op: "add_from_day" }>;

/** A lift from another day of the program, joining this one: what the card says, or why it can't. */
export function addFromDay(op: AddFromDay, day: ProgramDay, days: readonly ProgramDay[]): Item | Failure {
  const from = days.find((other) => other.day_key === op.from_day && other.day_key !== day.day_key);
  const slot = from?.prescriptions.find((item) => item.slot_key === op.slot_key);
  if (from === undefined || slot === undefined) {
    return failure("invalid_input", {
      message: `${op.slot_key} is not on another day called ${op.from_day}.`,
      fix: "Use a from_day and one of its slot_keys from get_program.",
    });
  }
  if (day.prescriptions.some((item) => item.exercise_id === slot.exercise_id)) {
    return failure("invalid_input", {
      message: `${day.name} already has ${exerciseName(slot.exercise_id)}.`,
      fix: "Add another lift, or give the one there more sets with change_sets.",
    });
  }
  const to = `${exerciseName(slot.exercise_id)}, ${plural(op.sets, "set")}`;
  return { kind: "added", where: `${day.name} · from ${from.name}`, slot_key: slot.slot_key, from: null, to };
}
