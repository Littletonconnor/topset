import { describe, expect, test } from "vitest";
import { deloadDue } from "./deloadDue.ts";

const lift = (id: string, stall: boolean) => ({ exercise_id: id, flags: { pr: [], stall, rpe_drift: false } });

describe("deload due", () => {
  test("two stalled lifts offer an early deload", () => {
    const out = deloadDue([lift("back-squat", true), lift("barbell-bench-press", true), lift("deadlift", false)], null);
    expect(out).toEqual({
      due: true,
      reason: "stalls",
      display:
        "Back Squat and Barbell Bench Press stalled. An early deload week could help: half the sets, 10% lighter, RPE 6 or lower.",
    });
  });

  test("one stall is not enough", () => {
    expect(deloadDue([lift("back-squat", true)], null)).toEqual({ due: false, reason: null, display: null });
  });

  test("5 training weeks since the last deload, none planned next week", () => {
    expect(deloadDue([], { week: 6, deloads: [] })).toMatchObject({ due: true, reason: "weeks" });
    expect(deloadDue([], { week: 6, deloads: [] }).display).toMatch(/^5 weeks of training since the last deload/);
    expect(deloadDue([], { week: 5, deloads: [] }).due).toBe(false);
    expect(deloadDue([], { week: 6, deloads: [7] }).due).toBe(false);
    expect(deloadDue([], { week: 9, deloads: [4] }).due).toBe(false);
    expect(deloadDue([], { week: 10, deloads: [4] }).due).toBe(true);
  });
});
