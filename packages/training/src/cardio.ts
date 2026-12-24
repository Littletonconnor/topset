// What counts as cardio, in one list: rides, machines, classes and swims
// beside the runs and walks. Cardio is a day trained and never lifting: it
// adds no hard sets, and a day of only cardio is not a day of lifting.
import { RUN_EXERCISES, WALK_EXERCISES } from "./runRecords.ts";

/** Rides, indoors and out. Their miles never join the miles on foot. */
export const RIDE_EXERCISES: readonly string[] = [
  "spin-bike",
  "stationary-bike",
  "assault-bike",
  "outdoor-cycling",
  "recumbent-bike",
  "bike-sprint",
  "air-bike-intervals",
  "air-bike-arms-only",
  "mountain-biking",
  "gravel-ride",
];

/** Every other machine, class, swim and outing kept as cardio. */
export const OTHER_CARDIO_EXERCISES: readonly string[] = [
  "rowing-machine",
  "rowing-intervals",
  "outdoor-rowing",
  "elliptical",
  "lateral-elliptical",
  "backward-elliptical",
  "arc-trainer",
  "stair-climber",
  "stair-climber-intervals",
  "stepper-machine",
  "recumbent-stepper",
  "vertical-climber",
  "versa-climber-intervals",
  "jacob-s-ladder",
  "upper-body-ergometer",
  "standing-arm-bike",
  "ski-erg",
  "ski-erg-intervals",
  "cross-country-skiing",
  "jump-rope",
  "hiit-class",
  "dance-class",
  "mixed-cardio",
  "step-aerobics",
  "heavy-bag",
  "shadowboxing",
  "swimming",
  "swim-intervals",
  "open-water-swim",
  "kickboard-swim",
  "pool-running",
  "easy-run",
  "tempo-run",
  "track-intervals",
  "treadmill-intervals",
  "treadmill-incline-run",
];

export type CardioFamily = "run" | "walk" | "ride" | "other";

const FAMILIES: ReadonlyMap<string, CardioFamily> = new Map<string, CardioFamily>([
  ...RUN_EXERCISES.map((id) => [id, "run"] as const),
  ...WALK_EXERCISES.map((id) => [id, "walk"] as const),
  ...RIDE_EXERCISES.map((id) => [id, "ride"] as const),
  ...OTHER_CARDIO_EXERCISES.map((id) => [id, "other"] as const),
]);

/** Which cardio an exercise is; null for a lift. */
export function cardioFamily(exerciseId: string): CardioFamily | null {
  return FAMILIES.get(exerciseId) ?? null;
}

/** True for a run, walk, ride, class, swim or cardio machine. */
export function isCardio(exerciseId: string): boolean {
  return FAMILIES.has(exerciseId);
}
