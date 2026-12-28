// What validate_program says about a program and the lifter's gym: lifts that
// need equipment it doesn't list, and lifts the lifter took out. Both only
// warn: the lifter knows what they train on better than a list does.
import type { Equipment } from "@topset/schema/equipment.ts";
import type { ExerciseID } from "@topset/schema/ids.ts";
import type { ProgramDay } from "@topset/schema/program.ts";
import { missingGear } from "@topset/training/gymGear.ts";
import { exerciseById } from "./catalog.ts";
import type { Finding } from "./programNormalize.ts";

/** Lifts that need something the default gym doesn't list. */
export function equipmentWarnings(days: readonly ProgramDay[], equipment: readonly Equipment[] | null): Finding[] {
  if (equipment === null) {
    return [];
  }
  const owned = new Set(equipment);
  return days.flatMap((day, i) =>
    day.prescriptions.flatMap((item, j) => {
      const exercise = exerciseById(item.exercise_id);
      const missing = exercise === undefined ? [] : missingGear(exercise.equipment, owned);
      if (exercise === undefined || missing.length === 0) {
        return [];
      }
      const needs = missing.map((need) => need.replaceAll("_", " ")).join(", ");
      return [
        {
          code: "missing_equipment",
          path: `days[${i}].prescriptions[${j}]`,
          message: `${exercise.name} needs ${needs}, which your gym doesn't list.`,
        },
      ];
    }),
  );
}

/** Lifts the lifter took out of their gym. */
export function removedWarnings(days: readonly ProgramDay[], removed: ReadonlySet<ExerciseID>): Finding[] {
  return days.flatMap((day, i) =>
    day.prescriptions.flatMap((item, j) =>
      removed.has(item.exercise_id)
        ? [
            {
              code: "removed_exercise",
              path: `days[${i}].prescriptions[${j}]`,
              message: `${exerciseById(item.exercise_id)?.name ?? item.exercise_id} isn't in your gym; you took it out.`,
            },
          ]
        : [],
    ),
  );
}
