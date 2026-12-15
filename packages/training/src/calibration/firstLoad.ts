// The working load a calibration asks for, and calibrations for many lifts
// at once, each related lift worked out once.
import { snapLoad } from "../loads.ts";
import type { Exposure } from "../progression/types.ts";
import { DEFAULT_GYM } from "../types.ts";
import type { GymInput } from "../types.ts";
import { calibrate } from "./calibration.ts";
import type { Calibration, CalibrationExercise, CalibrationLifter } from "./types.ts";
import { lightestLoad } from "./floor.ts";
import type { FloorExercise } from "./floor.ts";
import { LIFT_RATIOS } from "./priors.ts";

/** How far toward the light end of the estimate each state aims. */
const LIGHT_END: Readonly<Record<Calibration["state"], number>> = { finding: 1, settling: 0.5, calibrated: 0 };

/** The share of e1RM that lands `reps` at `rpe`: the e1RM formula solved for load. */
export function shareFor(reps: number, rpe: number): number {
  return 30 / (30 + reps + 10 - rpe);
}

/**
 * The working load for reps @ RPE from a calibration: the estimate's light end
 * while it is still finding the weight, halfway while settling, the estimate
 * itself once calibrated. Rounded down to the gym, never under the lightest
 * load the kit has; a floor pull under plate height goes on blocks.
 */
export function calibratedLoad(
  calibration: Calibration,
  target: { readonly reps: number; readonly rpe: number },
  { exercise, gym = DEFAULT_GYM }: { readonly exercise: FloorExercise; readonly gym?: GymInput },
): number {
  const light = 1 - LIGHT_END[calibration.state] * calibration.spread;
  const raw = calibration.e1rm_lb * light * shareFor(target.reps, target.rpe);
  const floor = lightestLoad(exercise, gym);
  return Math.max(floor, snapLoad(raw, { loadingType: exercise.loading_type, gym, mode: "down" }));
}

export interface ManyInput {
  readonly lifter: CalibrationLifter;
  readonly as_of: string;
  /** Each lift's sessions, most recent first, by exercise id. */
  readonly histories: Readonly<Record<string, readonly Exposure[]>>;
  readonly exercise: (id: string) => CalibrationExercise | undefined;
}

/** Calibrations for `ids`, following each lift's ratio to the lift it comes from. */
export function calibrateMany(ids: readonly string[], input: ManyInput): Map<string, Calibration> {
  const done = new Map<string, Calibration>();
  const busy = new Set<string>();
  const resolve = (id: string): Calibration | null => {
    const hit = done.get(id);
    if (hit !== undefined) {
      return hit;
    }
    const exercise = input.exercise(id);
    if (exercise === undefined || busy.has(id)) {
      return null;
    }
    busy.add(id);
    const history = input.histories[id] ?? [];
    const result = calibrate({ exercise, lifter: input.lifter, history, as_of: input.as_of }, resolve);
    busy.delete(id);
    done.set(id, result);
    return result;
  };
  for (const id of ids) {
    resolve(id);
  }
  return new Map(
    ids.flatMap((id) => {
      const found = done.get(id);
      return found === undefined ? [] : [[id, found] as const];
    }),
  );
}

/** The lifts whose first guess can come from this one. */
export function liftsFrom(id: string): string[] {
  return Object.entries(LIFT_RATIOS).flatMap(([child, ratio]) => (ratio.from === id ? [child] : []));
}
