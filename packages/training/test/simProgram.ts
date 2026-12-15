// The program every simulated lifter runs: two full-body days in turn, six
// weeks a block with the sixth a deload, and the gyms they train in.
import { readFileSync } from "node:fs";
import type { CalibrationExercise } from "../src/calibration/types.ts";
import type { PrescriptionInput } from "../src/progression/types.ts";
import { KG_PER_LB } from "../src/units.ts";
import type { GymInput, LoadingType, Tracking } from "../src/types.ts";

export interface SimExercise extends CalibrationExercise {
  readonly loading_type: LoadingType;
  readonly tracking: Tracking;
}

const catalog = (
  JSON.parse(readFileSync(new URL("../../catalog/exercises.json", import.meta.url), "utf8")) as {
    exercises: SimExercise[];
  }
).exercises;
const byId = new Map(catalog.map((e) => [e.id, e]));

export function exercise(id: string): SimExercise | undefined {
  return byId.get(id);
}

export interface Slot {
  readonly exercise_id: string;
  readonly prescription: PrescriptionInput;
}

const rx = (sets: number, reps: [number, number], rpe: [number, number]): PrescriptionInput => ({
  sets,
  reps: { min: reps[0], max: reps[1] },
  rpe: { min: rpe[0], max: rpe[1] },
  target: { kind: "rpe" },
});

/** Day A and day B. `pull` is pull-ups, or assisted pull-ups for a lifter who can't do one yet. */
export function days(pull: "pull-up" | "assisted-pull-up"): readonly (readonly Slot[])[] {
  return [
    [
      { exercise_id: "back-squat", prescription: rx(3, [5, 8], [7, 8]) },
      { exercise_id: "barbell-bench-press", prescription: rx(3, [6, 10], [7, 8]) },
      { exercise_id: "barbell-row", prescription: rx(3, [8, 10], [7, 8]) },
      { exercise_id: "dumbbell-lateral-raise", prescription: rx(3, [12, 15], [8, 9]) },
    ],
    [
      { exercise_id: "deadlift", prescription: rx(2, [4, 6], [7, 8]) },
      { exercise_id: "overhead-press", prescription: rx(3, [6, 10], [7, 8]) },
      { exercise_id: pull, prescription: rx(3, [6, 10], [7, 8]) },
      { exercise_id: "leg-press", prescription: rx(3, [10, 15], [7, 8]) },
      { exercise_id: "lat-pulldown", prescription: rx(3, [10, 12], [7, 8]) },
      { exercise_id: "dumbbell-curl", prescription: rx(3, [10, 12], [8, 9]) },
    ],
  ];
}

export const BLOCK_WEEKS = 6;
export const DELOAD = { sets_delta: -1, load_pct: -10 } as const;

/** The sixth week of every block is a deload. */
export function isDeloadWeek(week: number): boolean {
  return week % BLOCK_WEEKS === BLOCK_WEEKS - 1;
}

const kg = (n: number): number => n / KG_PER_LB;

export const LB_GYM: GymInput = {
  bar_lb: 45,
  plates_lb: [45, 35, 25, 10, 5, 2.5],
  dumbbells: { min_lb: 5, max_lb: 100, step_lb: 5 },
  machine_step_lb: 5,
};

export const KG_GYM: GymInput = {
  bar_lb: kg(20),
  plates_lb: [25, 20, 15, 10, 5, 2.5, 1.25].map(kg),
  dumbbells: { min_lb: kg(2), max_lb: kg(50), step_lb: kg(2) },
  machine_step_lb: kg(5),
};

/** A hotel gym: light dumbbells, a small stack, no barbell. */
export function hotelGym(home: GymInput): GymInput {
  const metric = home === KG_GYM;
  return {
    ...home,
    dumbbells: metric ? { min_lb: kg(2), max_lb: kg(22), step_lb: kg(2) } : { min_lb: 5, max_lb: 50, step_lb: 5 },
  };
}

export const KG_STEPS = { barbell: kg(2.5), dumbbell: kg(2), machine: kg(5), cable: kg(5) } as const;
