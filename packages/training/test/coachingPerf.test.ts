// Speed budgets for the coaching rules that run as a set is logged or a lift
// is swapped: the rating offset and swap candidates.
import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";
import { ratingOffset } from "../src/ratingOffset.ts";
import type { OffsetExposure } from "../src/ratingOffset.ts";
import { swapCandidates } from "../src/swaps.ts";
import type { SwapExercise } from "../src/swaps.ts";
import { addDays } from "../src/weeks.ts";

function fastestMs(run: () => unknown, times: number): number {
  let fastest = Number.POSITIVE_INFINITY;
  for (let i = 0; i < times; i += 1) {
    const start = performance.now();
    run();
    fastest = Math.min(fastest, performance.now() - start);
  }
  return fastest;
}

const swapCatalog = (
  JSON.parse(readFileSync(new URL("../../catalog/exercises.json", import.meta.url), "utf8")) as {
    readonly exercises: readonly SwapExercise[];
  }
).exercises;

/** 40 lifts, each trained twice a week for a year, 3 rated sets a session. */
function yearOfLifts(): OffsetExposure[][] {
  return Array.from({ length: 40 }, (_lift, lift) =>
    Array.from({ length: 104 }, (_week, week) => ({
      local_date: addDays("2026-01-05", week * 3 + (lift % 3)),
      sets: [
        { load_lb: 100 + lift + week, reps: 8, rpe: 8 },
        { load_lb: 100 + lift + week, reps: 8, rpe: 9 },
        { load_lb: 100 + lift + week, reps: 10, rpe: 10 },
      ],
    })),
  );
}

describe("coaching budgets", () => {
  test("the rating offset for 40 lifts over a year (8 weeks read) ≤ 5 ms", () => {
    const input = { lifts: yearOfLifts(), experience: "intermediate", as_of: "2026-12-31" } as const;
    expect(fastestMs(() => ratingOffset(input), 20)).toBeLessThan(5);
  });

  test("swaps for a lift over the whole catalog ≤ 2 ms", () => {
    const squat = swapCatalog.find((e) => e.id === "back-squat") ?? swapCatalog[0];
    expect(squat).toBeDefined();
    const run = () => (squat === undefined ? [] : swapCandidates({ exercise: squat, catalog: swapCatalog }));
    expect(fastestMs(run, 50)).toBeLessThan(2);
  });
});
