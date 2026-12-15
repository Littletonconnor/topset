// Kilograms: loads stay pounds inside, display strings and the plate grid follow
// the lifter's unit. Every other test reads pounds, the default.
import { afterEach, describe, expect, test } from "vitest";
import { formatDelta, formatLb, formatSet, unitSymbol } from "../src/display.ts";
import { snapLoad } from "../src/loads.ts";
import { nextTarget } from "../src/progression/nextTarget.ts";
import { e1rmTrend } from "../src/trend.ts";
import type { GymInput, SetInput } from "../src/types.ts";
import { KG_PER_LB, displayUnit, gymQuarterLb, toPounds, useDisplayUnit } from "../src/units.ts";

const kg = (value: number): number => toPounds(value, "kg");

/** A gym set up in kilograms: 20 kg bar, 25 → 1.25 kg plates, dumbbells 2–50 by 2, stacks by 2.5. */
const KG_GYM: GymInput = {
  bar_lb: kg(20),
  plates_lb: [25, 20, 15, 10, 5, 2.5, 1.25].map(kg),
  dumbbells: { min_lb: kg(2), max_lb: kg(50), step_lb: kg(2) },
  machine_step_lb: kg(2.5),
};

/** Snaps a kilogram target in the kilogram gym and reads it back in kilograms. */
const at = (target: number, loadingType: "barbell" | "dumbbell" | "machine"): number =>
  snapLoad(kg(target), { loadingType, gym: KG_GYM }) * KG_PER_LB;

afterEach(() => {
  useDisplayUnit(() => "lb");
});

describe("display in kilograms", () => {
  test("loads read in the lifter's unit; pounds stay as they were", () => {
    expect(formatSet({ load_lb: 225, reps: 5, rpe: 8 })).toBe("225 × 5 @ 8");
    useDisplayUnit(() => "kg");
    expect(displayUnit()).toBe("kg");
    expect(unitSymbol()).toBe("kg");
    expect(formatSet({ load_lb: kg(100), reps: 5, rpe: 8 })).toBe("100 × 5 @ 8");
    expect(formatLb(kg(102.5))).toBe("102.5");
    expect(formatLb(kg(101.25))).toBe("101.25");
    expect(formatLb(kg(82.78))).toBe("82.78");
    expect(formatLb(kg(97.5))).toBe("97.5");
    expect(formatLb(kg(112.34), true)).toBe("112");
    expect(formatLb(kg(1240))).toBe("1,240");
    expect(formatDelta(kg(2.5))).toBe("+2.5");
    expect(formatDelta(-kg(5))).toBe("−5");
    expect(formatDelta(0)).toBe("=");
  });

  test("history entered in pounds reads like plates in kilograms", () => {
    useDisplayUnit(() => "kg");
    expect(formatLb(215)).toBe("97.5");
    expect(formatLb(182.5)).toBe("83");
    expect(formatLb(135)).toBe("61");
    expect(formatSet({ load_lb: 215, reps: 6, rpe: 8 })).toBe("97.5 × 6 @ 8");
    expect(formatLb(212.345)).toBe("96.32");
  });

  test("a trend reads in kilograms a week", () => {
    useDisplayUnit(() => "kg");
    const weeks = [0, 1, 2, 3].map((i) => ({
      week_of: `2026-11-${String(2 + i * 7).padStart(2, "0")}`,
      e1rm_lb: 300 + i * 5,
    }));
    expect(e1rmTrend(weeks, 4)?.display).toBe("Up 2.3 kg a week over 3 weeks");
  });

  test("progression speaks the lifter's unit", () => {
    useDisplayUnit(() => "kg");
    const sets: SetInput[] = [1, 2, 3].map(() => ({ type: "working", load_lb: kg(100), reps: 8, rpe: 7 }));
    const result = nextTarget({
      rule: { kind: "double", miss_limit: 2, miss_action: "drop_10" },
      prescription: {
        sets: 3,
        reps: { min: 6, max: 8 },
        rpe: { min: 7, max: 8 },
        target: { kind: "load", load_lb: kg(100) },
      },
      exercise: { loading_type: "barbell", tracking: "weight_reps" },
      history: [{ local_date: "2026-12-07", sets }],
      gym: KG_GYM,
      steps: { barbell: kg(2.5), dumbbell: kg(2), machine: kg(2.5), cable: kg(2.5) },
    });
    expect((result.load_lb ?? 0) * KG_PER_LB).toBeCloseTo(102.5, 6);
    expect(result.because).toContain("2.5 kg");
  });
});

describe("a gym in kilograms", () => {
  test("sits on a 0.25 kg grid; a pound gym on 0.25 lb", () => {
    expect(gymQuarterLb(KG_GYM)).toBeCloseTo(0.25 / KG_PER_LB, 9);
    expect(
      gymQuarterLb({ bar_lb: 45, plates_lb: [45, 2.5, 1.25], dumbbells: { step_lb: 5 }, machine_step_lb: 5 }),
    ).toBe(0.25);
  });

  test("snaps AI loads to what the kilogram gym can load", () => {
    expect(at(101.5, "barbell")).toBeCloseTo(102.5, 6);
    expect(at(61, "barbell")).toBeCloseTo(60, 6);
    expect(at(63, "barbell")).toBeCloseTo(62.5, 6);
    expect(at(13, "dumbbell")).toBeCloseTo(12, 6);
    expect(at(41, "machine")).toBeCloseTo(40, 6);
  });
});
