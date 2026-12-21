import { describe, expect, test } from "vitest";
import type { LoggedSession } from "./history.ts";
import { calibrationChain, calibrationDisplay, liftCalibrations, nearFailureSessions } from "./liftCalibration.ts";

function session(
  date: string,
  id: string,
  sets: { load_lb: number; reps: number; rpe: number | null }[],
): LoggedSession {
  return {
    id: `ses_${date}`,
    local_date: date,
    status: "completed",
    bodyweight_lb: null,
    day_key: null,
    exercises: [{ exercise_id: id, slot_key: null, sets: sets.map((set) => ({ type: "working", ...set })) }],
  };
}

const athlete = { experience: "intermediate", sex: "male", bodyweight_lb: 180 } as const;

describe("lift calibration", () => {
  test("the chain follows each lift's first guess back to the lift it comes from", () => {
    expect(calibrationChain("romanian-deadlift")).toEqual(["romanian-deadlift", "deadlift", "back-squat"]);
    expect(calibrationChain("leg-extension")).toEqual(["leg-extension"]);
  });

  test("near-failure sessions count working sets at RPE 9 or 10, up to 6", () => {
    const hard = Array.from({ length: 8 }, (_, i) =>
      session(`2026-11-0${i + 1}`, "back-squat", [{ load_lb: 300, reps: 5, rpe: 9 }]),
    );
    expect(nearFailureSessions(hard.slice(0, 2))).toBe(2);
    expect(nearFailureSessions(hard)).toBe(6);
    expect(nearFailureSessions([session("2026-11-01", "back-squat", [{ load_lb: 300, reps: 5, rpe: 8 }])])).toBe(0);
  });

  test("a lift never logged guesses from a related lift with logged sets", () => {
    const squats = ["2026-11-02", "2026-11-05", "2026-11-09"].map((date) =>
      session(date, "back-squat", [{ load_lb: 300, reps: 5, rpe: 8 }]),
    );
    const found = liftCalibrations(["barbell-bench-press"], {
      athlete,
      sessions: squats,
      nearFailure: 0,
      asOf: "2026-11-10",
    }).get("barbell-bench-press");
    expect(found).toMatchObject({ state: "finding", source: "related", from_exercise_id: "back-squat" });
    expect(found === undefined ? "" : calibrationDisplay(found)).toMatch(
      /^Still finding its weight: est. max about \d+ \(\d+–\d+\), guessed from Back Squat\. Starts light/,
    );
  });

  test("with nothing logged, bench guesses from bodyweight", () => {
    const found = liftCalibrations(["barbell-bench-press"], {
      athlete,
      sessions: [],
      nearFailure: 0,
      asOf: "2026-11-10",
    });
    expect(found.get("barbell-bench-press")).toMatchObject({ state: "finding", source: "bodyweight", e1rm_lb: 180 });
  });
});
