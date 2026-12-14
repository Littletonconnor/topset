import { describe, expect, test } from "vitest";
import { calibrate } from "../src/calibration/calibration.ts";
import { calibrateMany, calibratedLoad, liftsFrom, shareFor } from "../src/calibration/firstLoad.ts";
import type { Calibration, CalibrationExercise, CalibrationLifter } from "../src/calibration/types.ts";
import type { Exposure } from "../src/progression/types.ts";
import { fixture } from "./loadFixture.ts";

interface Case {
  readonly name: string;
  readonly lifter: CalibrationLifter;
  readonly as_of: string;
  readonly histories: Readonly<Record<string, readonly Exposure[]>>;
  readonly id: string;
  readonly target: { readonly reps: number; readonly rpe: number };
  readonly expected: { readonly calibration: Calibration; readonly load_lb: number };
}

const doc = fixture("calibration") as {
  readonly exercises: Readonly<Record<string, CalibrationExercise>>;
  readonly cases: readonly Case[];
};
const exercise = (id: string): CalibrationExercise | undefined => doc.exercises[id];

function must<T>(value: T | undefined): T {
  if (value === undefined) {
    throw new Error("missing from the fixture");
  }
  return value;
}

describe("calibration.json", () => {
  test.each(doc.cases)("$name", (c) => {
    const found = calibrateMany([c.id], { lifter: c.lifter, as_of: c.as_of, histories: c.histories, exercise });
    const calibration = must(found.get(c.id));
    expect(calibration).toEqual(c.expected.calibration);
    expect(calibratedLoad(calibration, c.target, { exercise: must(doc.exercises[c.id]) })).toBe(c.expected.load_lb);
  });
});

describe("calibration", () => {
  test("a lift with nothing logged and no related lift starts at its floor", () => {
    const ex = must(exercise("leg-extension"));
    const lifter: CalibrationLifter = { experience: "new", sex: null, bodyweight_lb: null, near_failure_sessions: 0 };
    expect(calibrate({ exercise: ex, lifter, history: [], as_of: "2026-12-01" })).toMatchObject({
      source: "floor",
      state: "finding",
    });
  });

  test("an unknown id gives nothing", () => {
    const lifter: CalibrationLifter = { experience: "new", sex: null, bodyweight_lb: null, near_failure_sessions: 0 };
    expect(calibrateMany(["nope"], { lifter, as_of: "2026-12-01", histories: {}, exercise }).size).toBe(0);
  });

  test("the share of e1RM for 10 reps at RPE 10 is three quarters", () => {
    expect(shareFor(10, 10)).toBeCloseTo(0.75);
  });

  test("incline, dumbbell bench, overhead press and more take their first guess from bench", () => {
    expect(liftsFrom("barbell-bench-press")).toContain("incline-barbell-bench-press");
  });
});
