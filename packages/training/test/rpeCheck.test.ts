import { describe, expect, test } from "vitest";
import type { Exposure, WorkSet } from "../src/exposures.ts";
import { rpeCheck } from "../src/rpeCheck.ts";

/** A session of working sets, with only what rpeCheck reads filled in. */
function session(date: string, sets: WorkSet[]): Exposure {
  return {
    exercise_id: "barbell-bench-press",
    local_date: date,
    week_of: date,
    e1rm_lb: null,
    e1rm_set: null,
    top_set: null,
    tonnage_lb: 0,
    hard_sets: 0,
    sets,
    unrated_sets: 0,
    prs: [],
  };
}

describe("rpeCheck", () => {
  test("a later set past what a rating said was possible beats it", () => {
    // 200 × 7 @ 9 says 8 were possible: 200 × 10 a week later beats it by 2.
    // 200 × 8 @ 8 says 10 were possible: 200 × 10 only matches it.
    const check = rpeCheck(
      [
        session("2026-11-02", [
          { load_lb: 200, reps: 7, rpe: 9 },
          { load_lb: 200, reps: 8, rpe: 8 },
        ]),
        session("2026-11-09", [{ load_lb: 200, reps: 10, rpe: 9 }]),
      ],
      "2026-11-20",
    );
    expect(check).toEqual({
      checked: 3,
      beaten: [
        {
          date: "2026-11-02",
          load_lb: 200,
          reps: 7,
          rpe: 9,
          beaten_on: "2026-11-09",
          beaten_load_lb: 200,
          beaten_reps: 10,
          by: 2,
        },
      ],
    });
  });

  test("a later set at a lighter load, or the same day, never beats a rating", () => {
    const check = rpeCheck(
      [
        session("2026-11-02", [
          { load_lb: 200, reps: 5, rpe: 10 },
          { load_lb: 200, reps: 9, rpe: 8 },
        ]),
        session("2026-11-09", [{ load_lb: 185, reps: 12, rpe: 9 }]),
      ],
      "2026-11-20",
    );
    expect(check?.beaten).toEqual([]);
  });

  test("says nothing with fewer than 3 sets rated 8 or harder in the last 8 weeks", () => {
    const old = session("2026-08-01", [{ load_lb: 200, reps: 5, rpe: 9 }]);
    const easy = session("2026-11-02", [
      { load_lb: 185, reps: 8, rpe: 7 },
      { load_lb: 185, reps: 8, rpe: 9 },
      { load_lb: 185, reps: 8, rpe: null },
    ]);
    expect(rpeCheck([old, easy], "2026-11-20")).toBeNull();
  });
});
