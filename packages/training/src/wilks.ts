// Wilks: a powerlifting total scaled by body weight, so lifters of different
// sizes can compare. The original formula (Robert Wilks): total in kg × 500
// over a fifth-order polynomial of body weight in kg, with one set of
// coefficients for men and one for women. Only the three competition lifts
// count, and only their plain barbell forms.
import { KG_PER_LB } from "./units.ts";

export type WilksScale = "men" | "women";

/** The catalog ids that make a Wilks total: back squat, bench press, deadlift. */
export const WILKS_LIFTS = ["back-squat", "barbell-bench-press", "deadlift"] as const;

const COEFFICIENTS: Record<WilksScale, readonly number[]> = {
  men: [-216.0475144, 16.2606339, -0.002388645, -0.00113732, 7.01863e-6, -1.291e-8],
  women: [594.31747775582, -27.23842536447, 0.82112226871, -0.00930733913, 4.731582e-5, -9.054e-8],
};

/** The body weights, in kg, the formula was fitted over; heavier or lighter scores as the edge. */
const RANGE_KG: Record<WilksScale, readonly [number, number]> = {
  men: [40, 201.9],
  women: [26.51, 154.53],
};

/** The scale for a profile's sex, or null when the profile names neither. */
export function wilksScale(sex: string | null): WilksScale | null {
  if (sex === "male") {
    return "men";
  }
  if (sex === "female") {
    return "women";
  }
  return null;
}

/** The multiplier for one kg of total at this body weight. */
export function wilksCoefficient(bodyweightLb: number, scale: WilksScale): number {
  const [low, high] = RANGE_KG[scale];
  const kg = Math.min(high, Math.max(low, bodyweightLb * KG_PER_LB));
  const denominator = COEFFICIENTS[scale].reduce((sum, c, power) => sum + c * kg ** power, 0);
  return 500 / denominator;
}

/** Wilks points for a load in pounds (a total, or one lift's share of it), to a tenth. */
export function wilks(totalLb: number, bodyweightLb: number, scale: WilksScale): number {
  return Math.round(totalLb * KG_PER_LB * wilksCoefficient(bodyweightLb, scale) * 10) / 10;
}
