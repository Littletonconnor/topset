// Where a guess with nothing behind it starts, and the lightest load a lift can ask for.
import { smallestPairLb } from "../barLoads.ts";
import { DEFAULT_GYM } from "../types.ts";
import type { GymInput, LoadingType } from "../types.ts";
import { plateHeightLb, startsFromFloor } from "../warmups.ts";

export interface FloorExercise {
  readonly id: string;
  readonly loading_type: LoadingType;
  readonly movement_pattern: string;
}

/** The first guess with nothing behind it: plate height for a floor pull (135 lb), the empty bar, the lightest dumbbell, one stack plate, or nothing added. */
export function calibrationFloor(exercise: FloorExercise, gym: GymInput = DEFAULT_GYM): number {
  if (exercise.loading_type === "barbell" && startsFromFloor(exercise.id, exercise.movement_pattern, "barbell")) {
    return plateHeightLb(gym);
  }
  return lightestLoad(exercise, gym);
}

/** The lightest load a working set can ask for: the empty bar (a floor pull goes on blocks), the lightest dumbbell, one stack plate, or nothing added. */
export function lightestLoad(exercise: FloorExercise, gym: GymInput = DEFAULT_GYM): number {
  switch (exercise.loading_type) {
    case "barbell": {
      return gym.bar_is === "one_end" ? smallestPairLb(gym) : gym.bar_lb;
    }
    case "dumbbell": {
      return gym.dumbbells.min_lb;
    }
    case "machine":
    case "cable": {
      return (gym.machine_base_lb ?? 0) > 0 ? (gym.machine_base_lb ?? 0) : gym.machine_step_lb;
    }
    case "bodyweight":
    case "time": {
      return 0;
    }
  }
}
