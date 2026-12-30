// Lift levels: Beginner to Elite on one lift, judged against lifters of the
// same sex, size and age. The base standards are men's estimated maxes at
// 180 lb body weight, as multiples of body weight, for the squat, bench press
// and deadlift. They bend along the DOTS body-weight curve, with DOTS's female
// coefficients for women's standards, and ease with the masters age multiple
// from 40. Lifts the calibration priors relate to those three by a measured
// ratio inherit their standards through it. Any other lift has no level.
import { KG_PER_LB } from "./units.ts";

/** Whose standards a lift is judged by. */
export type LevelScale = "men" | "women";

export const LEVELS = ["beginner", "novice", "intermediate", "advanced", "elite"] as const;
export type Level = (typeof LEVELS)[number];

/** Men's estimated max at 180 lb body weight, as a multiple of body weight, Beginner to Elite. */
const BASE: Readonly<Record<string, readonly number[]>> = {
  "back-squat": [0.81, 1.16, 1.61, 2.12, 2.68],
  "barbell-bench-press": [0.67, 0.92, 1.23, 1.58, 1.96],
  deadlift: [1.08, 1.45, 1.89, 2.39, 2.92],
};

interface Derived {
  from: string;
  men: number;
  women: number;
}

/** Lifts standards reach through a measured ratio to a base lift (calibration priors). */
const DERIVED: Readonly<Record<string, Derived>> = {
  "front-squat": { from: "back-squat", men: 0.8, women: 0.83 },
  "incline-barbell-bench-press": { from: "barbell-bench-press", men: 0.85, women: 0.85 },
  "dumbbell-bench-press": { from: "barbell-bench-press", men: 0.38, women: 0.38 },
  "overhead-press": { from: "barbell-bench-press", men: 0.64, women: 0.64 },
  "barbell-row": { from: "barbell-bench-press", men: 0.85, women: 0.85 },
  "romanian-deadlift": { from: "deadlift", men: 0.7, women: 0.7 },
};

/** The lifts that have levels. */
export const LEVEL_LIFTS: readonly string[] = [...Object.keys(BASE), ...Object.keys(DERIVED)];

const DOTS: Record<LevelScale, readonly number[]> = {
  men: [-307.75076, 24.0900756, -0.1918759221, 0.0007391293, -0.000001093],
  women: [-57.96288, 13.6175032, -0.1126655495, 0.0005158568, -0.0000010706],
};
const DOTS_RANGE_KG: Record<LevelScale, readonly [number, number]> = { men: [40, 210], women: [40, 150] };
const REFERENCE_KG = 180 * KG_PER_LB;

/** McCulloch masters age multiples from 40 to 80; older lifters use 80's. */
const MASTERS = [
  1, 1.01, 1.02, 1.031, 1.043, 1.055, 1.068, 1.082, 1.097, 1.113, 1.13, 1.147, 1.165, 1.184, 1.204, 1.225, 1.246, 1.268,
  1.291, 1.315, 1.34, 1.366, 1.393, 1.421, 1.45, 1.48, 1.511, 1.543, 1.576, 1.61, 1.645, 1.681, 1.718, 1.756, 1.795,
  1.835, 1.876, 1.918, 1.961, 2.005, 2.05,
];

/** Above the line by this share before a level goes up; below by DOWN before it comes down. */
export const LEVEL_UP = 0.01;
export const LEVEL_DOWN = 0.03;

function dots(kg: number, scale: LevelScale): number {
  const [low, high] = DOTS_RANGE_KG[scale];
  const clamped = Math.min(high, Math.max(low, kg));
  return DOTS[scale].reduce((sum, c, power) => sum + c * clamped ** power, 0);
}

/** The masters multiple for an age; 1 under 40. */
export function ageMultiple(age: number | null): number {
  if (age === null || age < 40) {
    return 1;
  }
  return MASTERS[Math.min(MASTERS.length - 1, Math.floor(age) - 40)] ?? 1;
}

function multiples(liftId: string, scale: LevelScale): readonly number[] | null {
  const base = BASE[liftId];
  if (base) {
    return base;
  }
  const derived = DERIVED[liftId];
  const from = derived ? BASE[derived.from] : undefined;
  return derived && from ? from.map((m) => m * derived[scale]) : null;
}

export interface LevelLifter {
  scale: LevelScale;
  bodyweightLb: number;
  /** The age reached this year, or null when unknown. */
  age: number | null;
}

/** The estimated max, in pounds to a tenth, each level starts at; null when the lift has no standards. */
export function levelThresholds(liftId: string, lifter: LevelLifter): number[] | null {
  const m = multiples(liftId, lifter.scale);
  if (!m) {
    return null;
  }
  const bend = dots(lifter.bodyweightLb * KG_PER_LB, lifter.scale) / dots(REFERENCE_KG, "men");
  const ease = ageMultiple(lifter.age);
  return m.map((multiple) => Math.round(((multiple * 180 * bend) / ease) * 10) / 10);
}

export interface LiftLevel {
  level: Level;
  /** The next level and the estimated max it starts at, or null at Elite. */
  next: { level: Level; atLb: number } | null;
}

function plainIndex(e1rmLb: number, lines: readonly number[]): number {
  let index = 0;
  for (const [i, line] of lines.entries()) {
    if (e1rmLb >= line) {
      index = i;
    }
  }
  return index;
}

function heldIndex(e1rmLb: number, lines: readonly number[], previous: Level): number {
  let held = LEVELS.indexOf(previous);
  while (held + 1 < lines.length && e1rmLb >= (lines[held + 1] ?? Infinity) * (1 + LEVEL_UP)) {
    held += 1;
  }
  while (held > 0 && e1rmLb < (lines[held] ?? 0) * (1 - LEVEL_DOWN)) {
    held -= 1;
  }
  return held;
}

export interface LevelInput {
  liftId: string;
  e1rmLb: number;
  /** The level shown last time, if any. */
  previous?: Level;
}

/**
 * The level an estimated max earns. With the level shown last time, it goes
 * up only once past the next line by LEVEL_UP and down only once under its own
 * line by LEVEL_DOWN, so body-weight swings don't flip it. Below Beginner's
 * line is still Beginner.
 */
export function liftLevel(input: LevelInput, lifter: LevelLifter): LiftLevel | null {
  const lines = levelThresholds(input.liftId, lifter);
  if (!lines) {
    return null;
  }
  const index =
    input.previous === undefined ? plainIndex(input.e1rmLb, lines) : heldIndex(input.e1rmLb, lines, input.previous);
  const level = LEVELS[index] ?? "beginner";
  const nextLevel = LEVELS[index + 1];
  const nextLine = lines[index + 1];
  return {
    level,
    next: nextLevel !== undefined && nextLine !== undefined ? { level: nextLevel, atLb: nextLine } : null,
  };
}
