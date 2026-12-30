// Warm-up sets before a lift's first working set: how many, how heavy, how
// many reps. The tier follows the working reps and load, the lift's kit and
// whether its main muscles already worked this session.
import { smallestPairLb } from "./barLoads.ts";
import { snapLoad } from "./loads.ts";
import { DEFAULT_GYM } from "./types.ts";
import type { GymInput, LoadingType, Tracking } from "./types.ts";

export interface WarmUpInput {
  /** The first working set's load and reps. */
  readonly working_lb: number;
  readonly reps: number;
  readonly loading_type: LoadingType;
  readonly tracking: Tracking;
  readonly mechanic: "compound" | "isolation";
  /** A deadlift pulled from the floor: no bar set, nothing under plate height (135 lb, 60 kg). */
  readonly from_floor: boolean;
  /** Every main muscle of the lift already did a working set this session. */
  readonly warm: boolean;
  /** The lift is still finding its weight: always at least one feeler set before the work. */
  readonly calibrating: boolean;
  readonly gym?: GymInput;
}

export interface WarmUpSet {
  readonly load_lb: number;
  readonly reps: number;
}

/** A share of the working load and the reps done at it. */
type Step = readonly [share: number, reps: number];

export const WARMUP_MAX_SETS = 5;
/** The heavy tier starts this far over the bar (315 lb on a 45 lb bar). */
export const HEAVY_OVER_BAR_LB = 270;
/** The heaviest plate that is full size: 45 lb, or 20 kg (44.1 lb). */
const FULL_PLATE_LB = 45.5;
const BAR_REPS = 10;

const FEELER: readonly Step[] = [[0.55, 8]];
const BUILD: Partial<Record<LoadingType, readonly Step[]>> = {
  dumbbell: [
    [0.5, 8],
    [0.7, 4],
  ],
};
const BUILD_DEFAULT: readonly Step[] = [
  [0.5, 8],
  [0.75, 4],
];
const STRENGTH: Partial<Record<LoadingType, readonly Step[]>> = {
  barbell: [
    [0.4, 5],
    [0.6, 4],
    [0.8, 3],
  ],
  dumbbell: [
    [0.3, 8],
    [0.5, 5],
    [0.7, 3],
  ],
};
const STRENGTH_MACHINE: readonly Step[] = [
  [0.3, 8],
  [0.5, 5],
  [0.7, 3],
  [0.85, 1],
];
const WARM_STRENGTH: readonly Step[] = [[0.7, 3]];

/** True for a deadlift pulled from the floor, from the catalog's fields. */
export function startsFromFloor(id: string, movementPattern: string, loadingType: LoadingType): boolean {
  if (loadingType !== "barbell" || movementPattern !== "hinge" || !id.includes("deadlift")) {
    return false;
  }
  return !["romanian", "stiff-leg", "landmine"].some((word) => id.includes(word));
}

/** Where a bar with full-size plates sits: the bar and two of the largest full plates (135 lb, or 60 kg). */
export function plateHeightLb(gym: GymInput = DEFAULT_GYM): number {
  const full = gym.plates_lb.filter((p) => p > 0 && p <= FULL_PLATE_LB);
  return gym.bar_lb + 2 * (full.length === 0 ? 0 : Math.max(...full));
}

/** A floor pull lighter than plate height: the bar goes on blocks or stacked plates so it starts at mid-shin. */
export function onBlocks(load_lb: number, from_floor: boolean, gym: GymInput = DEFAULT_GYM): boolean {
  return from_floor && load_lb < plateHeightLb(gym) - 1e-6;
}

/** The gym's smallest load change for this kit. */
function increment(loadingType: LoadingType, gym: GymInput): number {
  if (loadingType === "barbell") {
    return smallestPairLb(gym);
  }
  return loadingType === "dumbbell" ? gym.dumbbells.step_lb : gym.machine_step_lb;
}

function tooLight(input: WarmUpInput, gym: GymInput, inc: number): boolean {
  if (input.loading_type === "barbell") {
    return input.working_lb <= gym.bar_lb;
  }
  return input.working_lb <= 2 * inc;
}

function isHeavy(input: WarmUpInput, gym: GymInput): boolean {
  return input.reps <= 3 || (input.loading_type === "barbell" && input.working_lb >= gym.bar_lb + HEAVY_OVER_BAR_LB);
}

/** A compound's tier when its main muscles already worked this session. */
function warmCompound(input: WarmUpInput, heavy: boolean): readonly Step[] {
  if (input.reps >= 8) {
    return FEELER;
  }
  return heavy ? [...WARM_STRENGTH, [0.85, 1]] : WARM_STRENGTH;
}

/** The tier's steps, or null for no warm-up. */
function steps(input: WarmUpInput, gym: GymInput): readonly Step[] | null {
  if (input.mechanic === "isolation") {
    return input.warm && !input.calibrating ? null : FEELER;
  }
  const heavy = isHeavy(input, gym);
  if (input.warm) {
    return warmCompound(input, heavy);
  }
  if (input.reps >= 8) {
    return BUILD[input.loading_type] ?? BUILD_DEFAULT;
  }
  const base = STRENGTH[input.loading_type] ?? STRENGTH_MACHINE;
  return heavy && input.loading_type === "barbell" ? [...base, [0.9, 1]] : base;
}

/** Midpoints where a jump is too big, at most one per gap. */
function withMidpoints(sets: readonly WarmUpSet[], input: WarmUpInput, gym: GymInput): WarmUpSet[] {
  const limit = Math.max(45, input.working_lb * 0.25);
  const out: WarmUpSet[] = [];
  for (const set of sets) {
    const prev = out.at(-1);
    if (prev !== undefined && set.load_lb - prev.load_lb > limit) {
      const mid = snapLoad((prev.load_lb + set.load_lb) / 2, { loadingType: input.loading_type, gym, mode: "down" });
      if (mid > prev.load_lb && mid < set.load_lb) {
        out.push({ load_lb: mid, reps: Math.min(set.reps + 1, 5) });
      }
    }
    out.push(set);
  }
  return out;
}

const RAMPED: ReadonlySet<LoadingType> = new Set(["barbell", "dumbbell", "machine", "cable"]);

/** The tier's sets before spacing: the bar set first, floor lifts from plate height unless the work is on blocks. */
function rawSets(input: WarmUpInput, tier: readonly Step[], gym: GymInput): WarmUpSet[] {
  const height = plateHeightLb(gym);
  const floor = input.from_floor && !onBlocks(input.working_lb, true, gym);
  const kit = input.loading_type;
  const maxReps = input.reps + 2;
  // A warm-up for more than the bar is never less than the bar.
  const least = kit === "barbell" ? gym.bar_lb : 0;
  const sets = tier.map(([share, reps]) => ({
    load_lb: Math.max(least, snapLoad(input.working_lb * share, { loadingType: kit, gym, mode: "down" })),
    reps: Math.min(reps, maxReps),
  }));
  const strength = input.mechanic === "compound" && !input.warm && input.reps <= 7;
  if (kit === "barbell" && strength && !floor) {
    sets.unshift({ load_lb: gym.bar_lb, reps: BAR_REPS });
  }
  return floor ? sets.map((s) => (s.load_lb < height ? { load_lb: height, reps: 5 } : s)) : sets;
}

/** Sets far enough apart and far enough under the work to be worth doing. */
function spaced(sets: readonly WarmUpSet[], working: number, inc: number): WarmUpSet[] {
  const top = working - Math.max(inc, working * 0.05, 10);
  const gap = Math.max(inc, 10);
  const kept: WarmUpSet[] = [];
  for (const set of sets) {
    const prev = kept.at(-1);
    const apart = prev === undefined || set.load_lb >= prev.load_lb + gap;
    if (set.load_lb > 0 && set.load_lb <= top && apart) {
      kept.push(set);
    }
  }
  return kept;
}

/** The warm-up sets for a lift, lightest first. Empty when it needs none. */
export function warmUpSets(input: WarmUpInput): WarmUpSet[] {
  const gym = input.gym ?? DEFAULT_GYM;
  const kit = input.loading_type;
  if (input.tracking !== "weight_reps" || input.working_lb <= 0 || !RAMPED.has(kit)) {
    return [];
  }
  const inc = increment(kit, gym);
  const tier = steps(input, gym);
  if (tier === null || tooLight(input, gym, inc)) {
    return [];
  }
  const kept = spaced(rawSets(input, tier, gym), input.working_lb, inc);
  return withMidpoints(kept, input, gym).slice(-WARMUP_MAX_SETS);
}
