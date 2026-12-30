import { describe, expect, test } from "vitest";
import { barbellLoads } from "../src/barLoads.ts";
import { snapLoad } from "../src/loads.ts";
import { nextTarget } from "../src/progression/nextTarget.ts";
import type { NextTargetInput } from "../src/progression/types.ts";
import { DEFAULT_GYM } from "../src/types.ts";
import type { SetInput } from "../src/types.ts";

const work = (load: number, reps: number, rpe: number | null = null): SetInput => ({
  type: "working",
  load_lb: load,
  reps,
  rpe,
});

function input(sets: SetInput[], overrides: Partial<NextTargetInput> = {}): NextTargetInput {
  return {
    rule: { kind: "double", miss_limit: 2, miss_action: "drop_10" },
    prescription: {
      sets: 3,
      reps: { min: 6, max: 8 },
      rpe: { min: 7, max: 8 },
      target: { kind: "load", load_lb: 185 },
    },
    exercise: { loading_type: "barbell", tracking: "weight_reps" },
    history: [{ local_date: "2026-12-02", sets }],
    ...overrides,
  };
}

describe("double progression invariants", () => {
  const repsOptions = [4, 5, 6, 7, 8, 9];
  const rpeOptions = [null, 7, 8, 9, 10];
  const all: SetInput[][] = [];
  for (const a of repsOptions) {
    for (const b of repsOptions) {
      for (const rpe of rpeOptions) {
        all.push([work(185, a, rpe), work(185, b, rpe), work(185, b, rpe)]);
      }
    }
  }

  test("before ratings are trusted, load goes up when every set reached the top within two RPE points of target", () => {
    for (const sets of all) {
      const result = nextTarget(input(sets));
      const earned = sets.every((s) => (s.reps ?? 0) >= 8 && (s.rpe === null || s.rpe <= 8 + 2));
      expect((result.load_lb ?? 0) > 185, JSON.stringify(sets)).toBe(earned);
    }
  });

  test("every suggestion is loadable and every reason fits in 80 characters", () => {
    const loadable = new Set(barbellLoads(DEFAULT_GYM));
    for (const sets of all) {
      const result = nextTarget(input(sets));
      expect(loadable.has(result.load_lb ?? -1)).toBe(true);
      expect(result.because.length).toBeLessThanOrEqual(80);
      expect(result.because).not.toMatch(/kg/i);
    }
  });

  test("is deterministic", () => {
    const a = nextTarget(input([work(185, 8, 8), work(185, 8, 8), work(185, 8, 8)]));
    const b = nextTarget(input([work(185, 8, 8), work(185, 8, 8), work(185, 8, 8)]));
    expect(a).toEqual(b);
  });

  test("warm-ups and drop sets don't count toward the judgement", () => {
    const sets: SetInput[] = [
      { type: "warmup", load_lb: 135, reps: 3, rpe: null },
      work(185, 8, 8),
      work(185, 8, 8),
      work(185, 8, 8),
      { type: "drop", load_lb: 135, reps: 4, rpe: 10 },
    ];
    expect(nextTarget(input(sets)).decision).toBe("add_load");
  });
});

describe("snapLoad never suggests something the gym can't load", () => {
  test("barbell, every quarter pound from 45 to 600", () => {
    const loadable = new Set(barbellLoads(DEFAULT_GYM));
    for (let q = 180; q <= 2400; q += 1) {
      for (const mode of ["nearest", "down", "up"] as const) {
        expect(loadable.has(snapLoad(q / 4, { loadingType: "barbell", gym: DEFAULT_GYM, mode }))).toBe(true);
      }
    }
  });

  test("down never goes over and up never goes under", () => {
    for (let q = 180; q <= 2400; q += 7) {
      expect(snapLoad(q / 4, { loadingType: "barbell", gym: DEFAULT_GYM, mode: "down" })).toBeLessThanOrEqual(q / 4);
      expect(snapLoad(q / 4, { loadingType: "barbell", gym: DEFAULT_GYM, mode: "up" })).toBeGreaterThanOrEqual(q / 4);
    }
  });
});
