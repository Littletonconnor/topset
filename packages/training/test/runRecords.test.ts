import { describe, expect, test } from "vitest";
import { isRun, isWalk, runPace, runRecords } from "../src/runRecords.ts";
import type { RunInput, RunRecords, RunUnit } from "../src/runRecords.ts";
import { fixture } from "./loadFixture.ts";

interface RunRecordsCase {
  readonly name: string;
  readonly input: { readonly runs: readonly RunInput[]; readonly unit: RunUnit };
  readonly expected: RunRecords;
}

const doc = fixture("run-records") as { readonly run_records: readonly RunRecordsCase[] };

describe("run-records.json", () => {
  test("has cases", () => {
    expect(doc.run_records.length).toBeGreaterThan(5);
  });
  test.each(doc.run_records)("$name", (c) => {
    expect(runRecords(c.input.runs, c.input.unit)).toEqual(c.expected);
  });
});

describe("run pace", () => {
  test("seconds per mile or km over the whole run", () => {
    expect(runPace({ metres: 5.2 * 1609.344, seconds: 2718 }, "mi")).toBe(523);
    expect(runPace({ metres: 5000, seconds: 1500 }, "km")).toBe(300);
  });
  test("no pace without a time or a distance", () => {
    expect(runPace({ metres: 5000, seconds: null }, "km")).toBeNull();
    expect(runPace({ metres: 0, seconds: 600 }, "km")).toBeNull();
  });
});

describe("runs and walks", () => {
  test("a walk or a hike is a walk, never a run, so running challenges leave it out", () => {
    expect(isWalk("walk")).toBe(true);
    expect(isWalk("hike")).toBe(true);
    expect(isRun("treadmill-walk")).toBe(false);
    expect(isWalk("outdoor-run")).toBe(false);
  });
});

describe("run records budget", () => {
  test("a year of daily runs with splits ≤ 2 ms (fastest of 20 runs)", () => {
    const runs: RunInput[] = Array.from({ length: 365 }, (_, i) => ({
      local_date: `2026-${String(1 + Math.floor(i / 31)).padStart(2, "0")}-${String(1 + (i % 28)).padStart(2, "0")}`,
      metres: 8000,
      seconds: 2400 + i,
      splits: Array.from({ length: 5 }, () => ({ metres: 1609.344, seconds: 480 })),
    }));
    let fastest = Infinity;
    for (let i = 0; i < 20; i += 1) {
      const start = performance.now();
      runRecords(runs, "mi");
      fastest = Math.min(fastest, performance.now() - start);
    }
    expect(fastest).toBeLessThan(2);
  });
});
