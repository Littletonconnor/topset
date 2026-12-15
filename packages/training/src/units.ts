// The lifter's weight unit. Loads are stored and computed in pounds; only what a
// person reads is converted. The unit of the call being answered comes from
// whoever serves it (the API sets it per request); everything else reads pounds.

export type WeightUnit = "lb" | "kg";

/** Exact, by definition of the international pound. */
export const KG_PER_LB = 0.45359237;

let source: () => WeightUnit = () => "lb";

/**
 * Where display strings read the unit from. The API points this at the
 * current request. Returns the source it replaced, to put back after.
 */
export function useDisplayUnit(read: () => WeightUnit): () => WeightUnit {
  const before = source;
  source = read;
  return before;
}

/** The unit display strings are written in right now. */
export function displayUnit(): WeightUnit {
  return source();
}

/** Pounds in the given unit. */
export function fromPounds(pounds: number, unit: WeightUnit): number {
  return unit === "kg" ? pounds * KG_PER_LB : pounds;
}

/** A value in the given unit, as pounds. */
export function toPounds(value: number, unit: WeightUnit): number {
  return unit === "kg" ? value / KG_PER_LB : value;
}

/** 0.25 kg in pounds: the plate grid of a gym whose equipment is in kilograms. */
const QUARTER_KG_LB = 0.25 / KG_PER_LB;

/**
 * The grid a gym's equipment sits on, in pounds: 0.25 lb when every size is a
 * whole quarter pound, else 0.25 kg. A gym set up in kilograms stores 20 kg as
 * 44.092… lb, which no quarter-pound grid holds.
 */
export function gymQuarterLb(gym: {
  readonly bar_lb: number;
  readonly plates_lb: readonly number[];
  readonly dumbbells: { readonly step_lb: number };
  readonly machine_step_lb: number;
}): number {
  const values = [gym.bar_lb, gym.machine_step_lb, gym.dumbbells.step_lb, ...gym.plates_lb];
  const onPounds = values.every((value) => Math.abs(value * 4 - Math.round(value * 4)) < 1e-6);
  return onPounds ? 0.25 : QUARTER_KG_LB;
}
