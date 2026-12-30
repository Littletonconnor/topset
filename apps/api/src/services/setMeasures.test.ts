import type { LoggedSet } from "@topset/schema/log.ts";
import { describe, expect, test } from "vitest";
import { exerciseSetsLine, measuredExercises, measuredSet, missesMeasure } from "./setMeasures.ts";

type TestSet = Pick<LoggedSet, "type" | "load_lb" | "reps" | "duration_s" | "distance_m" | "rpe">;

const set = (fields: Partial<TestSet>): TestSet => ({
  type: "working",
  load_lb: null,
  reps: null,
  duration_s: null,
  distance_m: null,
  rpe: null,
  ...fields,
});

describe("set measures", () => {
  test("a plank's seconds held in reps move to duration_s", () => {
    expect(measuredSet(set({ reps: 45 }), "time")).toMatchObject({ reps: null, duration_s: 45 });
  });

  test("a rep-based set is left as sent", () => {
    const sent = set({ load_lb: 185, reps: 8 });
    expect(measuredSet(sent, "weight_reps")).toBe(sent);
  });

  test("cardio needs distance or time, a carry needs distance", () => {
    expect(missesMeasure(set({ duration_s: 600 }), "distance_time")).toBe(false);
    expect(missesMeasure(set({}), "distance_time")).toBe(true);
    expect(missesMeasure(set({ load_lb: 70 }), "weight_distance")).toBe(true);
  });

  test("a synced session is stored with the gaps counted, never refused", () => {
    const { exercises, gaps } = measuredExercises([
      { exercise_id: "farmer-s-carry", sets: [set({ load_lb: 70, distance_m: 36.576 }), set({ load_lb: 70 })] },
    ]);
    expect(exercises[0]?.sets).toHaveLength(2);
    expect(gaps).toEqual({ count: 1, trackings: ["weight_distance"] });
  });

  test("a lift counted in reps may be done for time, as a HIIT workout's squats are", () => {
    const squat = set({ load_lb: 35, duration_s: 40 });
    expect(missesMeasure(squat, "weight_reps")).toBe(false);
    expect(missesMeasure(set({ duration_s: 40 }), "reps")).toBe(false);
    expect(exerciseSetsLine("goblet-squat", [squat, set({ load_lb: 35, reps: 12 })])).toBe("35 × 0:40, 35 × 12");
    expect(exerciseSetsLine("push-up", [set({ duration_s: 40 })])).toBe("0:40");
  });

  test("measured sets read in their own notation", () => {
    expect(exerciseSetsLine("plank", [set({ duration_s: 45 }), set({ reps: 40 })])).toBe("0:45, 0:40");
    expect(exerciseSetsLine("farmer-s-carry", [set({ load_lb: 70, distance_m: 36.576 })])).toBe("70 × 40 yd");
    expect(exerciseSetsLine("rowing-machine", [set({ distance_m: 500, duration_s: 118 })])).toBe("500 m in 1:58");
  });
});
