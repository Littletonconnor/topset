// The lightest sensible load for a lift: where a guess with nothing behind it starts.
import { DEFAULT_GYM } from "../types.ts";
import type { GymInput, LoadingType } from "../types.ts";
import { startsFromFloor } from "../warmups.ts";

export interface FloorExercise {
  readonly id: string;
  readonly loading_type: LoadingType;
  readonly movement_pattern: string;
}

/** The empty bar (135 lb from the floor), the lightest dumbbell, one stack plate, or nothing added. */
export function calibrationFloor(exercise: FloorExercise, gym: GymInput = DEFAULT_GYM): number {
  switch (exercise.loading_type) {
    case "barbell": {
      return startsFromFloor(exercise.id, exercise.movement_pattern, "barbell") ? 135 : gym.bar_lb;
    }
    case "dumbbell": {
      return gym.dumbbells.min_lb;
    }
    case "machine":
    case "cable": {
      return gym.machine_step_lb;
    }
    case "bodyweight":
    case "time": {
      return 0;
    }
  }
}
