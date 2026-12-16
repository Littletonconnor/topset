import { describe, expect, test } from "vitest";
import { pace } from "../src/progression/pace.ts";
import type { Pace, PaceInput } from "../src/progression/pace.ts";
import { addDays } from "../src/weeks.ts";
import { fixture } from "./loadFixture.ts";

interface PaceCase {
  readonly name: string;
  readonly input: PaceInput;
  readonly expected: Pace;
}

const doc = fixture("pace") as { readonly pace: readonly PaceCase[] };

describe("pace.json", () => {
  test("has cases", () => {
    expect(doc.pace.length).toBeGreaterThan(5);
  });
  test.each(doc.pace)("$name", (c) => {
    expect(pace(c.input)).toEqual(c.expected);
  });
});

describe("pace budget", () => {
  test("pace for 40 lifts from their last 10 sessions each ≤ 1 ms (fastest of 50 runs)", () => {
    const points = Array.from({ length: 10 }, (_, i) => ({
      local_date: addDays("2026-12-31", -4 * i),
      e1rm_lb: 300 - i,
    }));
    const run = () => {
      for (let lift = 0; lift < 40; lift += 1) {
        pace({ points, experience: "intermediate", mechanic: "compound" });
      }
    };
    run();
    let fastest = Number.POSITIVE_INFINITY;
    for (let i = 0; i < 50; i += 1) {
      const start = performance.now();
      run();
      fastest = Math.min(fastest, performance.now() - start);
    }
    expect(fastest).toBeLessThan(1);
  });
});
