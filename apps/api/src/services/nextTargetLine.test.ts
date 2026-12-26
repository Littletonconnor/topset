import type { NextTargetResult } from "@topset/training/progression/types.ts";
import { describe, expect, it } from "vitest";
import { nextTargetLine } from "./nextTargetLine.ts";

const raises: NextTargetResult = {
  load_lb: 15,
  reps: { min: 8, max: 12 },
  sets_delta: 0,
  decision: "add_load",
  because: "",
  rule_applied: "double",
};

describe("nextTargetLine", () => {
  it("reads load × reps, or BW × reps at bodyweight", () => {
    expect(nextTargetLine(raises, "short")).toBe("15 × 8–12");
    expect(nextTargetLine({ ...raises, load_lb: 0 }, "short")).toBe("BW × 8–12");
  });

  it("puts the first sets of a lift that moves one set at a time before the rest", () => {
    const first_sets = { sets: 1, load_lb: 20, reps: { min: 5, max: 8 } };
    expect(nextTargetLine({ ...raises, first_sets }, "short")).toBe("20 × 5–8 on set 1, then 15 × 8–12");
    const two = { ...raises, first_sets: { ...first_sets, sets: 2 } };
    expect(nextTargetLine(two, "short")).toBe("20 × 5–8 on sets 1 to 2, then 15 × 8–12");
  });
});
