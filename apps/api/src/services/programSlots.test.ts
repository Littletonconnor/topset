import { describe, expect, it } from "vitest";
import { lighterDays } from "./programSlots.ts";

describe("lighterDays", () => {
  it("marks a day every lift was scaled down on, as an early deload or an off day", () => {
    const days = lighterDays([
      { week: 3, dayKey: "upper-a", changes: [{ op: "scale_load", pct: -10 }] },
      { week: 3, dayKey: "lower-a", changes: [{ op: "scale_load", slot_key: "squat", pct: -10 }] },
      { week: 4, dayKey: "upper-a", changes: [{ op: "scale_load", pct: 5 }] },
      { week: 4, dayKey: "lower-a", changes: [{ op: "skip_day" }] },
    ]);
    expect([...days]).toEqual(["3 upper-a"]);
  });
});
