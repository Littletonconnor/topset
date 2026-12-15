// A simulated lifter's body: how strong each lift truly is, how that changes
// week to week, and what they log when they lift a load. Topset never sees
// these numbers; it only sees the sets, as it would from a real lifter.
import type { Experience } from "../src/calibration/priors.ts";
import type { WeightUnit } from "../src/units.ts";
import type { Range, SetInput, Tracking } from "../src/types.ts";
import type { Random } from "./simRandom.ts";

export type Kind =
  | "beginner"
  | "intermediate"
  | "advanced"
  | "staller"
  | "injured"
  | "traveller"
  | "irregular"
  | "older"
  | "ai";

/** Something that happens to the lifter in a given week of the year. */
export interface LifeEvent {
  readonly week: number;
  readonly kind: "layoff" | "injury" | "travel" | "plateau";
  readonly weeks: number;
}

export interface Persona {
  readonly id: string;
  readonly kind: Kind;
  readonly unit: WeightUnit;
  readonly sex: "male" | "female" | null;
  readonly age: number;
  readonly experience: Experience;
  readonly bodyweight_lb: number;
  readonly days_per_week: number;
  /** Each lift's true e1RM on day one, pounds (per hand for dumbbells). */
  readonly strength: Readonly<Record<string, number>>;
  /** How far above day one the lifter can get this year, as a multiple. */
  readonly ceiling: number;
  /** Weekly gain while far from the ceiling. */
  readonly gain: number;
  /** Reported RPE minus true RPE, on average. */
  readonly rpe_bias: number;
  readonly rpe_noise: number;
  /** Share of sets the lifter rates at all. */
  readonly rates: number;
  /** Stops at the target RPE, or goes to the top of the range. */
  readonly style: "by_rpe" | "to_top";
  readonly rule: "double" | "fixed" | "ai";
  readonly skip: number;
  readonly events: readonly LifeEvent[];
}

/** The lifter's true state, which changes as the year runs. */
export interface Body {
  readonly e1rm: Map<string, number>;
  readonly ceiling: Map<string, number>;
}

export function newBody(persona: Persona): Body {
  const e1rm = new Map(Object.entries(persona.strength));
  const ceiling = new Map([...e1rm].map(([id, e]) => [id, e * persona.ceiling]));
  return { e1rm, ceiling };
}

/** A week of training: lifts that were worked hard enough grow toward their ceiling, unless on a plateau. */
export function adapt(body: Body, gain: number, worked: ReadonlySet<string>): void {
  for (const [id, e] of body.e1rm) {
    const top = body.ceiling.get(id) ?? e;
    if (worked.has(id)) {
      body.e1rm.set(id, e + e * gain * Math.max(0, 1 - e / top));
    }
  }
}

/** A week away: from the third week off, 1% fades each week; an injury takes 15% at once. */
export function detrain(body: Body, weeksOff: number, injury: boolean): void {
  for (const [id, e] of body.e1rm) {
    let fade = weeksOff > 2 ? 0.99 : 1;
    if (injury) {
      fade = 0.85;
    }
    body.e1rm.set(id, e * fade);
  }
}

/** The load the lift is really moved against: bodyweight for reps-only lifts, less the help on assisted ones. */
export function effectiveLoad(tracking: Tracking, load: number, bodyweight: number): number {
  if (tracking === "reps") {
    return bodyweight + load;
  }
  if (tracking === "assisted_reps") {
    return Math.max(bodyweight * 0.1, bodyweight - load);
  }
  return load;
}

/** Reps to failure at this load for this e1RM (the e1RM formula solved for reps). */
export function repsToFailure(e1rm: number, load: number): number {
  return load <= 0 ? 30 : 30 * (e1rm / load - 1);
}

export interface Attempt {
  readonly load_lb: number;
  readonly reps: Range;
  readonly rpe: Range | null;
  /** Today's e1RM after form and fatigue. */
  readonly e1rm: number;
  readonly tracking: Tracking;
  readonly bodyweight: number;
}

/** One working set: the reps the lifter does and the RPE they log. */
export function liftSet(persona: Persona, attempt: Attempt, random: Random): { set: SetInput; trueRpe: number } {
  const moved = effectiveLoad(attempt.tracking, attempt.load_lb, attempt.bodyweight);
  const max = repsToFailure(attempt.e1rm, moved);
  const reserve = persona.style === "by_rpe" ? 10 - (attempt.rpe?.max ?? 9) : 0;
  let reps = Math.min(attempt.reps.max, Math.floor(max - reserve));
  if (reps < attempt.reps.min) {
    reps = Math.min(attempt.reps.min, Math.floor(max));
  }
  reps = Math.max(0, reps);
  const trueRpe = Math.min(10, 10 - (max - reps));
  const said = Math.round(trueRpe + persona.rpe_bias + random.normal(persona.rpe_noise));
  const rpe = random.chance(persona.rates) ? Math.min(10, Math.max(6, said)) : null;
  return { set: { type: "working", load_lb: attempt.load_lb, reps, rpe }, trueRpe };
}

/** The heaviest load that still allows `reps` with `reserve` reps left, for this e1RM. */
export function loadFor(e1rm: number, reps: number, reserve: number): number {
  return e1rm / (1 + (reps + reserve) / 30);
}
