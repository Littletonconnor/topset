import { describe, expect, test } from "vitest";
import { metTarget, rampedRpe, setRamp } from "../src/blockRamp.ts";
import type { RampLift, RampSlot, RampWeek } from "../src/blockRamp.ts";
import type { Range, SetInput } from "../src/types.ts";
import { fixture } from "./loadFixture.ts";

interface RpeCase {
  readonly name: string;
  readonly rpe: Range;
  readonly lift: RampLift;
  readonly at: RampWeek;
  readonly expected: Range;
}

interface MetCase {
  readonly name: string;
  readonly target: { readonly reps: Range | null; readonly rpe: Range | null };
  readonly sets: readonly SetInput[];
  readonly expected: boolean;
}

interface SetsCase {
  readonly name: string;
  readonly slots: readonly RampSlot[];
  readonly met: readonly (readonly string[])[];
  readonly cap: number;
  readonly expected: Readonly<Record<string, number>>;
}

const doc = fixture("block-ramp") as {
  readonly rpe: readonly RpeCase[];
  readonly met: readonly MetCase[];
  readonly sets: readonly SetsCase[];
};

describe("block-ramp.json", () => {
  test.each(doc.rpe)("rpe: $name", (c) => {
    expect(rampedRpe(c.rpe, c.lift, c.at)).toEqual(c.expected);
  });
  test.each(doc.met)("met: $name", (c) => {
    expect(metTarget(c.target, c.sets)).toBe(c.expected);
  });
  test.each(doc.sets)("sets: $name", (c) => {
    expect(Object.fromEntries(setRamp(c))).toEqual(c.expected);
  });
});
