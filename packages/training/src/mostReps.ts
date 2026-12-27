// Most reps at a weight: the best single set of a lift at that weight or
// heavier, from the workouts people log.
import type { Exposure } from "./exposures.ts";

/** Plates come in pounds or kilograms, so the nearest a gym can load, 60 kg for 135 lb, counts. */
const NEARLY = 0.97;

/** The most reps in one set at the weight, warm-ups left out; null without one. */
export function mostReps(exposures: readonly Exposure[], loadLb: number): number | null {
  const reps = exposures.flatMap((day) =>
    day.sets.flatMap((set) => (set.load_lb >= loadLb * NEARLY ? [set.reps] : [])),
  );
  return reps.length === 0 ? null : Math.max(...reps);
}
