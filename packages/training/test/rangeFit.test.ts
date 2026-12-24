import { describe, expect, test } from "vitest";
import type { Kit } from "../src/progression/inSession.ts";
import { fitToRange } from "../src/progression/rangeFit.ts";
import type { RangeFit, RangeFitInput } from "../src/progression/rangeFit.ts";
import { fixture } from "./loadFixture.ts";

interface Case {
  readonly name: string;
  readonly input: RangeFitInput;
  readonly kit: Kit;
  readonly expected: RangeFit | null;
}

const doc = fixture("range-fit") as { readonly cases: readonly Case[] };

describe("range-fit.json", () => {
  test.each(doc.cases)("$name", (c) => {
    expect(fitToRange(c.input, c.kit)).toEqual(c.expected);
  });

  test("the reps always land inside the range", () => {
    for (const load of [10, 25, 60, 135, 225]) {
      for (const reps of [1, 5, 8, 12, 20]) {
        for (const [min, max] of [
          [3, 5],
          [6, 8],
          [10, 14],
          [20, 30],
        ] as const) {
          const last = [{ load_lb: load, reps, rpe: 8 }];
          const fit = fitToRange({ load_lb: load, last, target: { reps: { min, max }, rpe_max: 9 } }, dumbbell);
          expect(fit === null || (fit.reps >= min && fit.reps <= max)).toBe(true);
        }
      }
    }
  });
});

const dumbbell: Kit = { loading_type: "dumbbell" };
