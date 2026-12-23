import type { Equipment } from "@topset/schema/vocab.ts";
import { describe, expect, test } from "vitest";
import { fullKit } from "./gymKit.ts";

/** What the first gym screen saved for a commercial gym: all it could ask about. */
const FIRST_COMMERCIAL: Equipment[] = [
  "band",
  "barbell",
  "bench",
  "cable",
  "dumbbell",
  "kettlebell",
  "machine",
  "pullup_bar",
  "smith_machine",
  "squat_rack",
];

describe("fullKit", () => {
  test("a commercial gym from before the full list has what a commercial gym has", () => {
    const kit = fullKit(FIRST_COMMERCIAL);
    expect(kit).toEqual(
      expect.arrayContaining([
        "incline_bench",
        "rope_attachment",
        "plate_loaded_machine",
        "dip_bars",
        "cardio_machine",
        "sled",
        "medicine_ball",
      ]),
    );
    expect(kit).not.toContain("atlas_stone");
  });

  test("a switch turned off takes what it stood for with it", () => {
    const kit = fullKit(FIRST_COMMERCIAL.filter((item) => item !== "machine" && item !== "bench"));
    expect(kit).not.toContain("machine");
    expect(kit).not.toContain("plate_loaded_machine");
    expect(kit).not.toContain("incline_bench");
    expect(kit).toContain("rope_attachment");
  });

  test("a home gym gets little it didn't say", () => {
    expect(fullKit(["barbell", "bench", "dumbbell"])).toEqual([
      "barbell",
      "bench",
      "dumbbell",
      "box",
      "incline_bench",
      "plate",
      "bodyweight",
    ]);
  });

  test("a list picked from the full one stands as it is", () => {
    expect(fullKit(["bodyweight", "bench", "cable"])).toEqual(["bodyweight", "bench", "cable"]);
  });
});
