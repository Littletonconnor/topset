// What a slot's target becomes when another exercise takes the slot.
import type { Prescription } from "@topset/schema/program.ts";
import type { CatalogRow } from "./catalog.ts";

/** Targets that name one exercise's weight: a load, bodyweight or an assist means nothing on another lift. */
const EXERCISE_BOUND: ReadonlySet<Prescription["target"]["kind"]> = new Set(["load", "bodyweight", "assisted"]);

/**
 * The target a swapped-in exercise starts from when the op gives none. A load
 * never carries across lifts (a 165 lb barbell row is no dumbbell row): the new
 * lift starts on RPE, or bodyweight when it is logged in reps alone, and the
 * app finds its weight.
 */
export function carriedTarget(
  target: Prescription["target"],
  tracking: CatalogRow["tracking"],
): Prescription["target"] {
  if (!EXERCISE_BOUND.has(target.kind)) {
    return target;
  }
  return tracking === "reps" ? { kind: "bodyweight", added_lb: null } : { kind: "rpe" };
}
