// The weights a gym has, for the calculator: a pound gym as the app starts from, and a kilogram one.
import { DEFAULT_GYM, DEFAULT_STEPS } from "@topset/training/types.ts";
import type { GymInput, StepsInput } from "@topset/training/types.ts";
import { toPounds } from "@topset/training/units.ts";
import type { WeightUnit } from "@topset/training/units.ts";

const kg = (value: number): number => toPounds(value, "kg");

export interface Gym {
  readonly weights: GymInput;
  readonly steps: StepsInput;
  /** Plates in the gym's own unit, heaviest first. */
  readonly plates: readonly number[];
}

const KG_PLATES = [25, 20, 15, 10, 5, 2.5, 1.25];

export const GYMS: Readonly<Record<WeightUnit, Gym>> = {
  lb: { weights: DEFAULT_GYM, steps: DEFAULT_STEPS, plates: DEFAULT_GYM.plates_lb },
  kg: {
    weights: {
      bar_lb: kg(20),
      plates_lb: KG_PLATES.map(kg),
      dumbbells: { min_lb: kg(2), max_lb: kg(50), step_lb: kg(2) },
      machine_step_lb: kg(2.5),
    },
    steps: { barbell: kg(2.5), dumbbell: kg(2), machine: kg(2.5), cable: kg(2.5) },
    plates: KG_PLATES,
  },
};

/** The plates that make up `side`, heaviest first. */
export function platesFor(side: number, unit: WeightUnit): number[] {
  const found: number[] = [];
  let left = side;
  for (const plate of GYMS[unit].plates) {
    while (left >= plate - 0.01) {
      found.push(plate);
      left -= plate;
    }
  }
  return found;
}
