import type { ExerciseInput } from "./types.ts";

/** The catalog's 25 muscles (exercise-catalog meta.vocab.muscles). */
export const MUSCLES = [
  "abductors",
  "abs",
  "adductors",
  "biceps",
  "brachialis",
  "calves",
  "cardio",
  "chest",
  "forearms",
  "front_delts",
  "glutes",
  "hamstrings",
  "hip_flexors",
  "lats",
  "lower_back",
  "neck",
  "obliques",
  "quads",
  "rear_delts",
  "side_delts",
  "tibialis",
  "traps",
  "triceps",
  "upper_back",
  "upper_chest",
] as const;
export type Muscle = (typeof MUSCLES)[number];

/** The groups get_training_summary reports with volume_by: "group". */
export const MUSCLE_GROUPS = [
  "chest",
  "back",
  "shoulders",
  "quads",
  "hamstrings",
  "glutes",
  "arms",
  "calves",
  "core",
] as const;
export type MuscleGroup = (typeof MUSCLE_GROUPS)[number];

/** Which group each muscle rolls up into. Neck and cardio count per muscle only. */
export const GROUP_OF: Readonly<Record<Muscle, MuscleGroup | null>> = {
  chest: "chest",
  upper_chest: "chest",
  lats: "back",
  upper_back: "back",
  traps: "back",
  lower_back: "back",
  front_delts: "shoulders",
  side_delts: "shoulders",
  rear_delts: "shoulders",
  quads: "quads",
  hamstrings: "hamstrings",
  glutes: "glutes",
  abductors: "glutes",
  adductors: "glutes",
  biceps: "arms",
  brachialis: "arms",
  triceps: "arms",
  forearms: "arms",
  calves: "calves",
  tibialis: "calves",
  abs: "core",
  obliques: "core",
  hip_flexors: "core",
  neck: null,
  cardio: null,
};

export const PRIMARY_CREDIT = 1;
export const SECONDARY_CREDIT = 0.5;

export function isMuscle(value: string): value is Muscle {
  return MUSCLES.some((muscle) => muscle === value);
}

export interface MuscleCredits {
  readonly muscles: readonly (readonly [Muscle, number])[];
  readonly groups: readonly (readonly [MuscleGroup, number])[];
}

const cache = new WeakMap<object, MuscleCredits>();

/**
 * What one hard set of an exercise is worth to each muscle and group.
 * Primary = 1, secondary = 0.5. A group takes its best muscle, not the sum,
 * so an incline press (upper chest 1, chest 0.5) is 1 chest set, not 1.5.
 */
export function muscleCredits(exercise: Pick<ExerciseInput, "primary_muscles" | "secondary_muscles">): MuscleCredits {
  const hit = cache.get(exercise);
  if (hit !== undefined) {
    return hit;
  }
  const muscles = new Map<Muscle, number>();
  const add = (names: readonly string[], credit: number): void => {
    for (const name of names) {
      if (isMuscle(name)) {
        muscles.set(name, Math.max(muscles.get(name) ?? 0, credit));
      }
    }
  };
  add(exercise.secondary_muscles, SECONDARY_CREDIT);
  add(exercise.primary_muscles, PRIMARY_CREDIT);
  const groups = new Map<MuscleGroup, number>();
  for (const [muscle, credit] of muscles) {
    const group = GROUP_OF[muscle];
    if (group !== null) {
      groups.set(group, Math.max(groups.get(group) ?? 0, credit));
    }
  }
  const result: MuscleCredits = { muscles: [...muscles], groups: [...groups] };
  cache.set(exercise, result);
  return result;
}
