// Hard sets a program gives each muscle and group, per day and per week:
// what the volume warnings in validate_program count.
import type { Prescription, ProgramDay } from "@topset/schema/program.ts";
import type { MuscleGroup } from "@topset/schema/vocab.ts";
import { muscleCredits } from "@topset/training/muscles.ts";
import type { Muscle } from "@topset/training/muscles.ts";
import { exerciseById } from "./catalog.ts";

/**
 * The muscle a set's volume counts toward. Volume limits are per muscle, not
 * per group: biceps and triceps, or side and rear delts, recover apart. Two
 * heads of one muscle count as one (upper chest is chest; brachialis works
 * with the biceps on every curl). Neck and cardio are not judged.
 */
const VOLUME_MUSCLE: Readonly<Record<Muscle, string | null>> = {
  abductors: "abductors",
  abs: "abs",
  adductors: "adductors",
  biceps: "biceps",
  brachialis: "biceps",
  calves: "calves",
  cardio: null,
  chest: "chest",
  forearms: "forearms",
  front_delts: "front delts",
  glutes: "glutes",
  hamstrings: "hamstrings",
  hip_flexors: "hip flexors",
  lats: "lats",
  lower_back: "lower back",
  neck: null,
  obliques: "obliques",
  quads: "quads",
  rear_delts: "rear delts",
  side_delts: "side delts",
  tibialis: "tibialis",
  traps: "traps",
  triceps: "triceps",
  upper_back: "upper back",
  upper_chest: "chest",
};

/** Hard sets per muscle: a set counts once per muscle at its best credit, so incline bench is 1 chest set, not 1.5. */
export function muscleSets(prescriptions: readonly Prescription[]): Map<string, number> {
  const totals = new Map<string, number>();
  for (const item of prescriptions) {
    const exercise = exerciseById(item.exercise_id);
    if (exercise === undefined) {
      continue;
    }
    const best = new Map<string, number>();
    for (const [muscle, credit] of muscleCredits(exercise).muscles) {
      const unit = VOLUME_MUSCLE[muscle];
      if (unit !== null) {
        best.set(unit, Math.max(best.get(unit) ?? 0, credit));
      }
    }
    for (const [unit, credit] of best) {
      totals.set(unit, (totals.get(unit) ?? 0) + credit * item.sets);
    }
  }
  return totals;
}

export function groupSets(prescriptions: readonly Prescription[]): Map<MuscleGroup, number> {
  const totals = new Map<MuscleGroup, number>();
  for (const item of prescriptions) {
    const exercise = exerciseById(item.exercise_id);
    if (exercise === undefined) {
      continue;
    }
    for (const [group, credit] of muscleCredits(exercise).groups) {
      totals.set(group, (totals.get(group) ?? 0) + credit * item.sets);
    }
  }
  return totals;
}

export function weeklyTotals<K>(perDay: readonly ReadonlyMap<K, number>[]): Map<K, number> {
  const weekly = new Map<K, number>();
  for (const day of perDay) {
    for (const [key, sets] of day) {
      weekly.set(key, (weekly.get(key) ?? 0) + sets);
    }
  }
  return weekly;
}

/** Groups some exercise in the program works directly, not just as a helper. */
export function directGroups(days: readonly ProgramDay[]): Set<MuscleGroup> {
  const direct = new Set<MuscleGroup>();
  for (const [group] of weeklyTotals(days.map((day) => groupSets(day.prescriptions)))) {
    const worked = days.some((day) =>
      day.prescriptions.some((item) => {
        const exercise = exerciseById(item.exercise_id);
        return (
          exercise !== undefined && muscleCredits(exercise).groups.some(([g, credit]) => g === group && credit === 1)
        );
      }),
    );
    if (worked) {
      direct.add(group);
    }
  }
  return direct;
}
