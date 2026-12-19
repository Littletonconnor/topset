import { describe, expect, test } from "vitest";
import { LEVEL_LIFTS, ageMultiple, levelThresholds, liftLevel } from "../src/liftLevel.ts";
import type { Level } from "../src/liftLevel.ts";
import type { WilksScale } from "../src/wilks.ts";
import { fixture } from "./loadFixture.ts";

interface Lifter {
  lift_id: string;
  scale: WilksScale;
  bodyweight_lb: number;
  age: number | null;
}
interface Thresholds extends Lifter {
  name: string;
  expected: number[] | null;
}
interface Levels extends Lifter {
  name: string;
  e1rm_lb: number;
  previous?: Level;
  expected: { level: Level; next: { level: Level; atLb: number } | null } | null;
}

const cases = fixture("lift-levels") as { thresholds: Thresholds[]; levels: Levels[] };
const at = (bw: number, age: number | null) =>
  levelThresholds("deadlift", { scale: "men", bodyweightLb: bw, age })?.[2] ?? 0;
const lifter = (c: Lifter) => ({ scale: c.scale, bodyweightLb: c.bodyweight_lb, age: c.age });

describe("lift-levels.json", () => {
  test.each(cases.thresholds)("$name", (c) => {
    expect(levelThresholds(c.lift_id, lifter(c))).toEqual(c.expected);
  });
  test.each(cases.levels)("$name", (c) => {
    const input = { liftId: c.lift_id, e1rmLb: c.e1rm_lb, ...(c.previous ? { previous: c.previous } : {}) };
    expect(liftLevel(input, lifter(c))).toEqual(c.expected);
  });
});

describe("levels", () => {
  test("every level lift rises from Beginner to Elite, for both scales", () => {
    for (const id of LEVEL_LIFTS) {
      for (const scale of ["men", "women"] as const) {
        const lines = levelThresholds(id, { scale, bodyweightLb: 160, age: null }) ?? [];
        expect(lines).toHaveLength(5);
        expect(lines.toSorted((a, b) => a - b)).toEqual(lines);
      }
    }
  });
  test("a heavier lifter needs more, an older one less", () => {
    expect(at(220, 30)).toBeGreaterThan(at(160, 30));
    expect(at(180, 60)).toBeLessThan(at(180, 39));
  });
  test("no age adjustment under 40", () => {
    expect(ageMultiple(null)).toBe(1);
    expect(ageMultiple(22)).toBe(1);
    expect(ageMultiple(40)).toBe(1);
    expect(ageMultiple(60)).toBe(1.34);
  });
});
