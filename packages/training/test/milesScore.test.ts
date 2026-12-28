import { describe, expect, test } from "vitest";
import { metresIn, milesScore, usualWeek } from "../src/milesScore.ts";

const MILE = 1609.344;
const runs = [
  { local_date: "2026-11-20", metres: 8000 },
  { local_date: "2026-11-27", metres: 12_000 },
  { local_date: "2026-12-14", metres: 5000 },
  { local_date: "2026-12-16", metres: 10_000 },
];

describe("metresIn", () => {
  test("adds the runs inside the span, ends included", () => {
    expect(metresIn(runs, { from: "2026-12-14", to: "2026-12-20" })).toBe(15_000);
    expect(metresIn(runs, { from: "2026-12-17", to: "2026-12-20" })).toBe(0);
  });
});

describe("usualWeek", () => {
  test("is the 4 weeks before, averaged; null without runs", () => {
    expect(usualWeek(runs, { from: "2026-11-16", to: "2026-12-13" })).toBe(5000);
    expect(usualWeek(runs, { from: "2026-10-01", to: "2026-10-28" })).toBeNull();
  });
});

describe("milesScore", () => {
  test("raw distance is whole metres", () => {
    expect(milesScore(16_093.44, null, false)).toBe(16_093);
  });

  test("evened, a 10-mile week on a usual 8 beats 15 on a usual 15", () => {
    const small = milesScore(10 * MILE, 8 * MILE, true);
    const big = milesScore(15 * MILE, 15 * MILE, true);
    expect(small).toBe(125);
    expect(big).toBe(100);
  });

  test("evened with no usual week counts against 5 km", () => {
    expect(milesScore(7500, null, true)).toBe(150);
  });
});
