// The fields each logged set needs, by the exercise's tracking: weight_reps
// needs load and reps, time needs a duration, and so on.
import type { LogSessionInput } from "@topset/schema/mcp/writeLog.ts";
import { cardioFamily, isCardio } from "@topset/training/cardio.ts";
import type { z } from "zod";
import { exerciseById } from "./catalog.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";

type Field = "load_lb" | "reps" | "duration_s" | "distance_m";

const NEEDS: Record<string, readonly Field[]> = {
  weight_reps: ["load_lb", "reps"],
  reps: ["reps"],
  assisted_reps: ["reps"],
  time: ["duration_s"],
  weight_time: ["load_lb", "duration_s"],
  weight_distance: ["load_lb", "distance_m"],
  distance_time: ["distance_m", "duration_s"],
};

/** A class or a machine can be time alone; a run or a walk is a distance. */
function needsOf(exerciseId: string): readonly Field[] {
  const family = cardioFamily(exerciseId);
  return family === "ride" || family === "other"
    ? ["duration_s"]
    : (NEEDS[exerciseById(exerciseId)?.tracking ?? ""] ?? []);
}

/** Heart rate and effort sent for a lift, which has no place to keep them; null when none was. */
export function checkCardio(input: z.infer<typeof LogSessionInput>): Failure | null {
  const at = input.exercises.findIndex(
    (entry) =>
      entry.cardio !== undefined &&
      !isCardio(entry.exercise_id) &&
      exerciseById(entry.exercise_id)?.tracking !== "distance_time",
  );
  if (at === -1) {
    return null;
  }
  return failure("invalid_input", {
    message: `exercises[${at}].cardio is only for a run, ride, class, swim or cardio machine.`,
    fix: "Leave cardio out for a lift; put its effort in each set's rpe.",
  });
}

/** The first set missing a field its exercise needs, as invalid_input; null when every set is complete. */
export function checkSets(input: z.infer<typeof LogSessionInput>): Failure | null {
  const issues = input.exercises.flatMap((entry, i) => {
    const exercise = exerciseById(entry.exercise_id);
    const needs = needsOf(entry.exercise_id);
    return entry.sets.flatMap((set, j) =>
      needs
        .filter((name) => set[name] === undefined)
        .map((name) => ({
          path: `exercises[${i}].sets[${j}].${name}`,
          message: `${exercise?.name ?? entry.exercise_id} is logged with ${needs.join(" and ")}.`,
        })),
    );
  });
  const first = issues[0];
  if (first === undefined) {
    return null;
  }
  return failure(
    "invalid_input",
    { message: `${first.path}: ${first.message}`, fix: "Add the missing fields in details.issues and call again." },
    { issues },
  );
}
