// The catalog's vocabularies. Written out so TypeScript knows each value; a
// test fails if they drift from packages/catalog (meta.vocab in exercises.json).
import { z } from "zod";

export const MovementPattern = z.enum([
  "ankle_dorsiflexion",
  "calf_raise",
  "cardio",
  "carry",
  "chest_fly",
  "core_anti_extension",
  "core_anti_rotation",
  "core_flexion",
  "core_lateral",
  "core_rotation",
  "decline_push",
  "dip",
  "elbow_extension",
  "elbow_flexion",
  "front_raise",
  "grip",
  "hinge",
  "hip_abduction",
  "hip_adduction",
  "hip_extension",
  "horizontal_pull",
  "horizontal_push",
  "incline_push",
  "knee_extension",
  "knee_flexion",
  "lateral_raise",
  "lunge",
  "neck",
  "olympic",
  "pullover",
  "rear_delt_fly",
  "shrug",
  "squat",
  "upright_row",
  "vertical_pull",
  "vertical_push",
  "wrist",
]);

export const Muscle = z.enum([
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
]);

export const Equipment = z.enum([
  "ab_wheel",
  "band",
  "barbell",
  "bench",
  "bodyweight",
  "box",
  "cable",
  "cambered_bar",
  "cardio_machine",
  "decline_bench",
  "dip_bars",
  "dip_belt",
  "dumbbell",
  "ez_bar",
  "ghd",
  "incline_bench",
  "kettlebell",
  "landmine",
  "machine",
  "neck_harness",
  "plate",
  "plate_loaded_machine",
  "preacher_bench",
  "pullup_bar",
  "rings",
  "roman_chair",
  "rope_attachment",
  "safety_squat_bar",
  "sled",
  "smith_machine",
  "squat_rack",
  "stability_ball",
  "swiss_bar",
  "trap_bar",
]);

/** Picks the weight step. */
export const LoadingType = z.enum(["barbell", "dumbbell", "machine", "cable", "bodyweight", "time"]);

/** Which Set fields apply: weight_reps needs load_lb and reps, time needs duration_s, and so on. */
export const Tracking = z.enum([
  "weight_reps",
  "reps",
  "assisted_reps",
  "time",
  "weight_time",
  "weight_distance",
  "distance_time",
]);

export const ExerciseIcon = z.enum([
  "abduction",
  "calf-raise",
  "cardio",
  "carry",
  "core",
  "curl",
  "dip",
  "fly",
  "hinge",
  "hip-thrust",
  "horizontal-press",
  "horizontal-pull",
  "incline-press",
  "leg-curl",
  "leg-extension",
  "lunge",
  "raise",
  "shrug",
  "squat",
  "triceps-extension",
  "vertical-press",
  "vertical-pull",
]);

export const EquipmentBadge = z.enum([
  "band",
  "barbell",
  "bodyweight",
  "cable",
  "cardio",
  "dumbbell",
  "kettlebell",
  "machine",
  "other",
  "plate",
  "smith",
  "specialty-bar",
]);

/** Muscle groups for weekly volume. A group takes the best muscle in it per set, not the sum. */
export const MuscleGroup = z.enum([
  "chest",
  "back",
  "shoulders",
  "quads",
  "hamstrings",
  "glutes",
  "arms",
  "calves",
  "core",
]);

export type MovementPattern = z.infer<typeof MovementPattern>;
export type Muscle = z.infer<typeof Muscle>;
export type Equipment = z.infer<typeof Equipment>;
export type LoadingType = z.infer<typeof LoadingType>;
export type Tracking = z.infer<typeof Tracking>;
export type MuscleGroup = z.infer<typeof MuscleGroup>;
