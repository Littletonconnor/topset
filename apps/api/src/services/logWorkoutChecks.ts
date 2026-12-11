// The fields each logged set needs, by the exercise's tracking: weight_reps
// needs load and reps, time needs a duration, and so on.
import type { LogSessionInput } from "@topset/schema/mcp/writeLog.ts";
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

/** The first set missing a field its exercise needs, as invalid_input; null when every set is complete. */
export function checkSets(input: z.infer<typeof LogSessionInput>): Failure | null {
  const issues = input.exercises.flatMap((entry, i) => {
    const exercise = exerciseById(entry.exercise_id);
    const needs = NEEDS[exercise?.tracking ?? ""] ?? [];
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
