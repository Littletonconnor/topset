import { describe, expect, test } from "vitest";
import { distanceMetres, distanceText, measuredSetText, paceText, setSeconds, timeText } from "../src/measures.ts";
import type { DistanceUnit } from "../src/measures.ts";
import type { Tracking } from "../src/types.ts";
import type { WeightUnit } from "../src/units.ts";
import { fixture } from "./loadFixture.ts";

interface Doc {
  distance: { metres: number; scale: DistanceUnit; unit: WeightUnit; expected: string }[];
  time: { seconds: number; expected: string }[];
  pace: { metres: number; seconds: number; scale: DistanceUnit; unit: WeightUnit; expected: string | null }[];
  sets: {
    tracking: Tracking;
    scale: DistanceUnit;
    set: { load_lb: number | null; reps: number | null; duration_s: number | null; distance_m: number | null };
    expected: string | null;
  }[];
}

const doc = fixture("measures") as Doc;

describe("measures.json", () => {
  test.each(doc.distance)("$metres m on $scale for $unit → $expected", (c) => {
    expect(distanceText(c.metres, c.scale, c.unit)).toBe(c.expected);
  });
  test.each(doc.time)("$seconds s → $expected", (c) => {
    expect(timeText(c.seconds)).toBe(c.expected);
  });
  test.each(doc.pace)("$metres m in $seconds s → $expected", (c) => {
    expect(paceText({ metres: c.metres, seconds: c.seconds, scale: c.scale }, c.unit)).toBe(c.expected);
  });
  test.each(doc.sets)("$tracking → $expected", (c) => {
    expect(measuredSetText(c.set, { tracking: c.tracking, scale: c.scale, loadText: String })).toBe(c.expected);
  });
});

describe("measures", () => {
  test("a typed distance round-trips to the same shown value", () => {
    for (const scale of ["short", "long", "metres"] as const) {
      for (const unit of ["lb", "kg"] as const) {
        expect(distanceText(distanceMetres(40, scale, unit), scale, unit)).toMatch(/^40 /u);
      }
    }
  });
  test("cardio seconds never come from reps", () => {
    expect(setSeconds({ reps: 12, duration_s: null }, "distance_time")).toBeNull();
    expect(setSeconds({ reps: 12, duration_s: null }, "weight_reps")).toBeNull();
  });
});
