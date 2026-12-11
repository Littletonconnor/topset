import { describe, expect, test } from "vitest";
import { bestE1rm, epleyRir, loadForReps, setE1rm } from "../src/e1rm.ts";
import { RPE_VALUES, rirFromRpe } from "../src/rpe.ts";

const barbell = { tracking: "weight_reps", loading_type: "barbell" } as const;
const squatAt = (rpe: number) => setE1rm({ type: "working", load_lb: 225, reps: 5, rpe }, barbell);

describe("epleyRir", () => {
  test("matches the plain formula, rounded half up, for every load, rep count and RPE", () => {
    const repsAndRir = Array.from({ length: 11 }, (_, i) => i + 2).flatMap((reps) =>
      RPE_VALUES.map((rpe) => [reps, rirFromRpe(rpe)] as const).filter(([, rir]) => reps + rir <= 12),
    );
    for (let quarter = 4; quarter <= 4 * 600; quarter += 3) {
      const load = quarter / 4;
      for (const [reps, rir] of repsAndRir) {
        // Exact rational value, then half-up: the integer version must agree.
        const exact = (load * (30 + reps + rir)) / 30;
        const expected = Math.floor(exact + 0.5 + 1e-9);
        expect(epleyRir(load, reps, rir)).toBe(expected);
      }
    }
  });

  test("more reps or more load never lowers the estimate", () => {
    for (let reps = 1; reps < 12; reps += 1) {
      expect(epleyRir(185, reps + 1, 0)).toBeGreaterThanOrEqual(epleyRir(185, reps, 0));
      expect(epleyRir(190, reps, 0)).toBeGreaterThanOrEqual(epleyRir(185, reps, 0));
    }
  });

  test("a harder RPE for the same set means a lower estimate", () => {
    expect(squatAt(10).e1rm_lb).toBeLessThan(squatAt(8).e1rm_lb ?? 0);
  });
});

describe("loadForReps", () => {
  test("inverts the estimate", () => {
    const e1rm = epleyRir(200, 6, 2);
    expect(Math.round(loadForReps(e1rm, 6, 2))).toBe(200);
    expect(loadForReps(300, 1, 0)).toBe(300);
  });
});

describe("bestE1rm", () => {
  test("is the best set, not an average, and ignores warm-ups", () => {
    const sets = [
      { type: "warmup", load_lb: 225, reps: 10, rpe: null },
      { type: "working", load_lb: 185, reps: 8, rpe: 8 },
      { type: "working", load_lb: 185, reps: 8, rpe: 8.5 },
      { type: "working", load_lb: 185, reps: 8, rpe: 9 },
    ] as const;
    expect(bestE1rm(sets, barbell)).toEqual({ e1rm_lb: 247, set_index: 1 });
  });

  test("is null when no set qualifies", () => {
    expect(bestE1rm([{ type: "warmup", load_lb: 135, reps: 5, rpe: null }], barbell)).toBeNull();
  });
});
