// A version's days as the schema has them now. A version is never edited, so
// one saved before a prescription gained a field is stored without it.
import { Prescription } from "@topset/schema/program.ts";
import type { ProgramDay } from "@topset/schema/program.ts";

/** Every field the schema has a default for, at that default. The required ones are always stored, so these never show. */
const LEFT_OUT = Prescription.parse({
  slot_key: "day.1",
  exercise_id: "back-squat",
  sets: 1,
  reps: null,
  target: { kind: "rpe" },
});

/** The stored days with each field they were saved without at its default. */
export function storedDays(days: readonly ProgramDay[]): ProgramDay[] {
  return days.map((day) => ({
    ...day,
    prescriptions: day.prescriptions.map((slot) => ({ ...LEFT_OUT, ...slot })),
  }));
}
