// The gym as one lift meets it: the weight of its own bar, and the steps of a
// stack as the lifter's own sets show them. The phone rounds the same way.
import { gymForLift, hasStack, stackOf } from "@topset/training/liftGym.ts";
import type { LiftHistory } from "@topset/training/exposures.ts";
import type { GymInput } from "@topset/training/types.ts";
import { exerciseById } from "./catalog.ts";

/** `lifts` is the lifter's history when it is read; without it a stack goes by the gym's step. */
export function liftGym(exerciseId: string, gym: GymInput, lifts?: LiftHistory): GymInput {
  const exercise = exerciseById(exerciseId);
  if (exercise === undefined) {
    return gym;
  }
  const days = hasStack(exercise) ? (lifts?.get(exerciseId) ?? []) : [];
  return gymForLift(gym, exercise, stackOf(days.map((day) => day.sets).toReversed(), gym));
}
