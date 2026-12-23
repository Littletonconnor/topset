import type { Equipment } from "@topset/schema/equipment.ts";
import { describe, expect, test } from "vitest";
import { fullKit } from "./gymKit.ts";
import { DEFAULT_GYM } from "./setup.ts";

// The rules themselves run from packages/training/fixtures/gym-gear.json.
describe("fullKit", () => {
  test("a gym from the first list gets what its answers stood for, a picked one stands", () => {
    const answers: Equipment[] = ["bench", "cable"];
    expect(fullKit(answers)).toEqual(expect.arrayContaining(["incline_bench", "rope_attachment", "dip_bars"]));
    expect(fullKit(["bodyweight", ...answers])).toEqual(["bodyweight", ...answers]);
  });

  test("a lifter with no gym yet is read as having a commercial one", () => {
    expect(DEFAULT_GYM.equipment).toEqual(expect.arrayContaining(["leg_press_machine", "ez_bar", "treadmill"]));
  });
});
