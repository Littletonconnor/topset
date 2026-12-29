// What to lift next time, from one workout: the app's own rules, with their answer in the visitor's unit.
import { bestE1rm } from "@topset/training/e1rm.ts";
import { snapLoad } from "@topset/training/loads.ts";
import { nextTarget } from "@topset/training/progression/nextTarget.ts";
import type { NextTargetResult } from "@topset/training/progression/types.ts";
import type { LoadingType, Range } from "@topset/training/types.ts";
import { fromPounds, toPounds } from "@topset/training/units.ts";
import type { WeightUnit } from "@topset/training/units.ts";
import { warmUpSets } from "@topset/training/warmups.ts";
import { GYMS, platesFor } from "./gyms.ts";

/** What the rules need to know about a lift. */
export interface LiftKit {
  readonly loading: LoadingType;
  readonly mechanic: "compound" | "isolation";
  readonly fromFloor: boolean;
}

export interface LastWorkout {
  readonly weight: number;
  readonly unit: WeightUnit;
  /** Reps for each set. */
  readonly reps: readonly number[];
  readonly aim: Range;
}

export interface NextWorkout {
  readonly weight: number;
  readonly unit: WeightUnit;
  readonly why: string;
  /** Plates on each side of the bar or sled, heaviest first. */
  readonly plates: readonly number[];
  readonly warmUps: readonly { readonly weight: number; readonly reps: number }[];
  /** The most they could lift once, or null after sets too long to tell from. */
  readonly max: number | null;
}

const TRACKING = "weight_reps";

/** Pounds in the visitor's unit, without the crumbs of converting there and back. */
const shown = (pounds: number, unit: WeightUnit): number => Math.round(fromPounds(pounds, unit) * 100) / 100;

const setsOf = ({ weight, unit, reps }: LastWorkout) =>
  reps.map((done) => ({ type: "working" as const, load_lb: toPounds(weight, unit), reps: done, rpe: null }));

function decide(kit: LiftKit, last: LastWorkout): NextTargetResult {
  const { weights, steps } = GYMS[last.unit];
  return nextTarget({
    rule: { kind: "double" },
    prescription: { sets: last.reps.length, reps: last.aim, rpe: null, target: { kind: "rpe" } },
    exercise: { loading_type: kit.loading, tracking: TRACKING },
    history: [{ local_date: "2026-01-05", sets: setsOf(last) }],
    gym: weights,
    steps,
  });
}

/** More reps than anyone needs before a big step up. */
const MOST_REPS = 40;

/** The reps on set 1 that earn the next weight, when it is a big step away. */
function repsToTry(kit: LiftKit, last: LastWorkout): number | null {
  const [, ...rest] = last.reps;
  for (let first = last.aim.max + 1; first <= MOST_REPS; first += 1) {
    if (decide(kit, { ...last, reps: [first, ...rest] }).decision === "add_load") {
      return first;
    }
  }
  return null;
}

function whySame(kit: LiftKit, last: LastWorkout, next: NextTargetResult): string {
  const { aim, reps } = last;
  if (next.decision === "hold") {
    return `Under ${aim.min} on a set, so stay here. If it keeps happening, go a little lighter.`;
  }
  if (reps.some((done) => done < aim.max)) {
    return `Same weight. Get ${aim.max} on every set, and it goes up.`;
  }
  const first = repsToTry(kit, last);
  return first === null
    ? "Same weight, and one more rep."
    : `Same weight, since the next one is a big jump. Get ${first} on set 1 to try it.`;
}

function why(kit: LiftKit, last: LastWorkout, next: NextTargetResult): string {
  const { weight, unit, aim, reps } = last;
  if (next.first_sets !== undefined) {
    return `Only on set 1, since it’s a big jump. Keep ${weight} ${unit} for the rest.`;
  }
  const load = shown(next.load_lb ?? 0, unit);
  if (load <= weight) {
    return whySame(kit, last, next);
  }
  const got = reps.every((done) => done === aim.max) ? `${aim.max}` : `${aim.max} or more`;
  return `You got ${got} on every set, so it goes up ${Math.round((load - weight) * 100) / 100} ${unit}.`;
}

/** Half of what goes on the bar or the sled. A dumbbell has no plates to load. */
function platesOf({ loading }: LiftKit, weight: number, unit: WeightUnit): number[] {
  if (loading === "dumbbell") {
    return [];
  }
  const bar = loading === "barbell" ? shown(GYMS[unit].weights.bar_lb, unit) : 0;
  return platesFor((weight - bar) / 2, unit);
}

function maxOf(kit: LiftKit, last: LastWorkout): number | null {
  const best = bestE1rm(setsOf(last), { loading_type: kit.loading, tracking: TRACKING });
  const step = last.unit === "kg" ? 2.5 : 5;
  return best === null ? null : Math.round(fromPounds(best.e1rm_lb, last.unit) / step) * step;
}

export function nextWorkout(kit: LiftKit, last: LastWorkout): NextWorkout {
  const { unit, aim } = last;
  const next = decide(kit, last);
  const pounds = next.first_sets?.load_lb ?? next.load_lb ?? toPounds(last.weight, unit);
  const weight = shown(pounds, unit);
  const warmUps = warmUpSets({
    working_lb: pounds,
    reps: next.first_sets?.reps.min ?? aim.min,
    loading_type: kit.loading,
    tracking: TRACKING,
    mechanic: kit.mechanic,
    from_floor: kit.fromFloor,
    warm: false,
    calibrating: false,
    gym: GYMS[unit].weights,
  });
  return {
    weight,
    unit,
    why: why(kit, last, next),
    plates: platesOf(kit, weight, unit),
    warmUps: warmUps.map(({ load_lb, reps }) => ({ weight: shown(load_lb, unit), reps })),
    max: maxOf(kit, last),
  };
}

/** A weight in the other unit, at the nearest one that gym has. */
export function inOtherUnit(kit: LiftKit, { weight, unit }: Pick<LastWorkout, "weight" | "unit">): number {
  const other = unit === "kg" ? "lb" : "kg";
  const near = snapLoad(toPounds(weight, unit), { loadingType: kit.loading, gym: GYMS[other].weights });
  return shown(near, other);
}
