// A gym as one lift meets it. The gym's own bar is its straight bar; an EZ
// bar, a trap bar or a landmine starts from a weight of its own. A plate-loaded
// machine goes up a pair of plates at a time, and a stack by the steps the
// lifter's own sets on it show.
import { smallestPairLb } from "./barLoads.ts";
import type { GymInput, LoadingType, SetInput, Tracking } from "./types.ts";
import { gymQuarterLb, toPounds } from "./units.ts";

/** What each kind of bar usually weighs empty, in a pound gym and a kilogram one. Makers differ, so it never holds a load up. */
const BARS: Readonly<Record<string, readonly [lb: number, kg: number]>> = {
  ez_bar: [25, 10],
  axle_bar: [25, 10],
  swiss_bar: [45, 20],
  trap_bar: [55, 25],
  log_bar: [50, 25],
  safety_squat_bar: [65, 30],
  cambered_bar: [65, 30],
  carry_frame: [65, 30],
  yoke: [185, 85],
};

/** Machines that take plates on both sides, not a pin. */
const PLATE_LOADED: ReadonlySet<string> = new Set(["plate_loaded_machine", "smith_machine", "sled"]);

/** Sessions of a lift its stack is read from, the most recent first. */
const STACK_SESSIONS = 15;
/** Different weights, and the sessions they come from, before a stack's steps are known. */
const STACK_LOADS = 4;
const STACK_DAYS = 3;
/** A stack never steps further than this many of the gym's own steps: 20 lb. */
const STACK_MOST = 4;

export interface LiftKit {
  readonly equipment: readonly string[];
  readonly loading_type: LoadingType;
  readonly tracking: Tracking;
}

/** A stack's plates: `step_lb` apart, the lightest at `base_lb` or, when that is 0, at the first step. */
export interface Stack {
  readonly step_lb: number;
  readonly base_lb: number;
}

type Sets = readonly Pick<SetInput, "load_lb">[];

const isPlateLoaded = (lift: LiftKit): boolean => lift.equipment.some((item) => PLATE_LOADED.has(item));

/** Whether a lift moves a pin in a stack, so its own sets can show the stack's steps. An assisted lift's number is help, not weight. */
export function hasStack(lift: LiftKit): boolean {
  return (
    (lift.loading_type === "machine" || lift.loading_type === "cable") &&
    lift.tracking !== "assisted_reps" &&
    !isPlateLoaded(lift)
  );
}

function gcd(a: number, b: number): number {
  return b === 0 ? a : gcd(b, a % b);
}

/**
 * The steps of a stack, from the working sets of its last sessions, most recent
 * first: 4 weights that all sit 10 lb apart mean a stack with no 5 lb steps.
 * Null until there is enough to go on, and as soon as one set is off the
 * steps, when the gym's own step stands.
 */
export function stackOf(sessions: readonly Sets[], gym: GymInput): Stack | null {
  const recent = sessions
    .slice(0, STACK_SESSIONS)
    .map((sets) => sets.map((s) => s.load_lb ?? 0).filter((lb) => lb > 0));
  const quarter = gymQuarterLb(gym);
  const loads = [...new Set(recent.flat().map((lb) => Math.round((lb / quarter) * 1000) / 1000))].toSorted(
    (a, b) => a - b,
  );
  const [lightest] = loads;
  if (
    lightest === undefined ||
    loads.length < STACK_LOADS ||
    recent.filter((sets) => sets.length > 0).length < STACK_DAYS ||
    loads.some((load) => !Number.isInteger(load))
  ) {
    return null;
  }
  const step = loads.reduce((all, load) => gcd(all, load - lightest), 0);
  const own = gym.machine_step_lb / quarter;
  return step > own + 1e-6 && step <= own * STACK_MOST + 1e-6
    ? { step_lb: step * quarter, base_lb: (lightest % step) * quarter }
    : null;
}

/** The gym with the bar, or the steps, this lift is loaded with. `stack` is what `stackOf` read for it. */
export function gymForLift<G extends GymInput>(gym: G, lift: LiftKit, stack: Stack | null = null): G {
  if (lift.loading_type === "barbell") {
    return onItsBar(gym, lift);
  }
  if (lift.loading_type !== "machine" && lift.loading_type !== "cable") {
    return gym;
  }
  if (isPlateLoaded(lift)) {
    return { ...gym, machine_step_lb: smallestPairLb(gym) };
  }
  return stack === null || !hasStack(lift)
    ? gym
    : { ...gym, machine_step_lb: stack.step_lb, machine_base_lb: stack.base_lb };
}

function onItsBar<G extends GymInput>(gym: G, lift: LiftKit): G {
  if (lift.equipment.includes("landmine")) {
    return { ...gym, bar_lb: 0, bar_is: "one_end" };
  }
  const bar = lift.equipment.map((item) => BARS[item]).find((weights) => weights !== undefined);
  if (bar === undefined) {
    return gym;
  }
  const [lb, kg] = bar;
  return { ...gym, bar_lb: gymQuarterLb(gym) === 0.25 ? lb : toPounds(kg, "kg"), bar_is: "usual" };
}
