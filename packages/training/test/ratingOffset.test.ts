import { describe, expect, test } from "vitest";
import { appliedOffset, correctedRpe, MAX_OFFSET, ratingOffset } from "../src/ratingOffset.ts";
import type { OffsetInput, RatingOffset } from "../src/ratingOffset.ts";
import { fixture } from "./loadFixture.ts";

interface OffsetCase {
  readonly name: string;
  readonly input: OffsetInput;
  readonly expected: { readonly offset: RatingOffset; readonly applied: number };
}

const doc = fixture("rating-offset") as {
  readonly offset: readonly OffsetCase[];
  readonly applied: readonly { readonly offset: RatingOffset; readonly expected: number }[];
  readonly corrected: readonly { readonly rpe: number; readonly applied: number; readonly expected: number }[];
};

describe("rating-offset.json", () => {
  test.each(doc.offset)("$name", (c) => {
    const offset = ratingOffset(c.input);
    expect(offset).toEqual(c.expected.offset);
    expect(appliedOffset(offset)).toBe(c.expected.applied);
  });
  test.each(doc.applied)("applied %#", (c) => {
    expect(appliedOffset(c.offset)).toBe(c.expected);
  });
  test.each(doc.corrected)("RPE $rpe with $applied", (c) => {
    expect(correctedRpe(c.rpe, c.applied)).toBe(c.expected);
  });
});

describe("rating offset", () => {
  test("never runs past 2 reps, however far later sets beat the ratings", () => {
    const lifts = [
      Array.from({ length: 8 }, (_, week) => ({
        local_date: `2026-11-${String(2 + week * 3).padStart(2, "0")}`,
        sets: [
          { load_lb: 100, reps: 5, rpe: 9 },
          { load_lb: 100, reps: 12, rpe: 10 },
        ],
      })),
    ];
    const offset = ratingOffset({ lifts, experience: "new", as_of: "2026-12-16" });
    expect(offset.reps).toBeLessThanOrEqual(MAX_OFFSET);
    expect(offset.reps).toBeGreaterThan(1);
  });

  test("no offset reads every rating as logged", () => {
    expect(appliedOffset(null)).toBe(0);
    expect(correctedRpe(8, 0)).toBe(8);
  });
});
