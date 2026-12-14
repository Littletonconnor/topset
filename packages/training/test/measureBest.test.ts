import { describe, expect, test } from "vitest";
import { measureBestKind, measureBestText, measureBestTitle, measureBestValue } from "../src/measureBest.ts";

const set = (fields: {
  type?: "warmup" | "working";
  load?: number;
  seconds?: number;
  metres?: number;
  reps?: number;
}) => ({
  type: fields.type ?? ("working" as const),
  reps: fields.reps ?? null,
  load_lb: fields.load ?? null,
  duration_s: fields.seconds ?? null,
  distance_m: fields.metres ?? null,
});

describe("measure best", () => {
  test("each measured type has its own best; lifts keep their e1RM", () => {
    expect(measureBestKind("time")).toBe("longest_hold");
    expect(measureBestKind("weight_time")).toBe("longest_hold");
    expect(measureBestKind("weight_distance")).toBe("heaviest_carry");
    expect(measureBestKind("distance_time")).toBe("farthest");
    expect(measureBestKind("weight_reps")).toBeNull();
    expect(measureBestKind("assisted_reps")).toBeNull();
    expect(measureBestTitle("farthest")).toBe("Farthest");
  });

  test("the best working set counts; warm-ups don't", () => {
    const holds = [set({ type: "warmup", seconds: 90 }), set({ seconds: 45 }), set({ seconds: 62 })];
    expect(measureBestValue("longest_hold", holds, "time")).toBe(62);
    // A hold logged before time had its own field keeps its seconds in reps.
    expect(measureBestValue("longest_hold", [set({ reps: 50 })], "time")).toBe(50);
    const carries = [set({ load: 70, metres: 40 }), set({ load: 90, metres: 30 })];
    expect(measureBestValue("heaviest_carry", carries, "weight_distance")).toBe(90);
    const rows = [set({ seconds: 118, metres: 500 }), set({ seconds: 500, metres: 2000 })];
    expect(measureBestValue("farthest", rows, "distance_time")).toBe(2000);
    expect(measureBestValue("farthest", [set({ seconds: 60 })], "distance_time")).toBeNull();
  });

  test("bests read in the lifter's units", () => {
    expect(measureBestText("longest_hold", 65, "short", "lb")).toBe("1:05");
    expect(measureBestText("heaviest_carry", 70, "short", "lb")).toBe("70 lb");
    expect(measureBestText("farthest", 2000, "metres", "lb")).toBe("2,000 m");
    expect(measureBestText("farthest", 1609.344, "long", "lb")).toBe("1 mi");
  });
});
