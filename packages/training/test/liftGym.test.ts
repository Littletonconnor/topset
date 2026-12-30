import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";
import { lightestLoad } from "../src/calibration/floor.ts";
import { gymForLift, stackOf } from "../src/liftGym.ts";
import type { LiftKit } from "../src/liftGym.ts";
import { lighterLoad, snapLoad } from "../src/loads.ts";
import type { SnapMode } from "../src/loads.ts";
import { DEFAULT_GYM } from "../src/types.ts";
import type { GymInput } from "../src/types.ts";
import { warmUpSets } from "../src/warmups.ts";
import { fixture } from "./loadFixture.ts";

interface Case extends LiftKit {
  readonly name: string;
  readonly gym: string;
  readonly sessions: readonly (readonly number[])[];
  readonly target: number;
  readonly mode: SnapMode;
  readonly expected: number;
}

const doc = fixture("lift-gym") as { gyms: Record<string, GymInput>; cases: Case[] };

describe("lift-gym.json", () => {
  test.each(doc.cases)("$name", (c) => {
    const gym = doc.gyms[c.gym];
    if (gym === undefined) {
      throw new Error(`Unknown gym ${c.gym}`);
    }
    const stack = stackOf(
      c.sessions.map((loads) => loads.map((load) => ({ load_lb: load }))),
      gym,
    );
    const own = gymForLift(gym, c, stack);
    expect(snapLoad(c.target, { loadingType: c.loading_type, gym: own, mode: c.mode })).toBeCloseTo(c.expected, 3);
  });
});

type Row = LiftKit & { readonly id: string };
const { exercises } = JSON.parse(readFileSync(new URL("../../catalog/exercises.json", import.meta.url), "utf8")) as {
  exercises: Row[];
};
const otherBars = exercises.filter((row) => row.loading_type === "barbell" && !row.equipment.includes("barbell"));

describe("every lift on a bar that isn't the straight one", () => {
  test("the catalog has them, and each has a bar of its own", () => {
    expect(otherBars.length).toBeGreaterThan(100);
    expect(otherBars.filter((row) => gymForLift(DEFAULT_GYM, row).bar_is === undefined)).toEqual([]);
  });

  test("a light load is never pushed up to the straight bar's 45 lb", () => {
    const pushed = otherBars.filter((row) => {
      const gym = gymForLift(DEFAULT_GYM, row);
      return [15, 25, 30, 35, 40].some((load) => snapLoad(load, { loadingType: "barbell", gym }) !== load);
    });
    expect(pushed).toEqual([]);
  });
});

const ez = gymForLift(DEFAULT_GYM, { equipment: ["ez_bar"], loading_type: "barbell", tracking: "weight_reps" });
const landmine = gymForLift(DEFAULT_GYM, {
  equipment: ["landmine"],
  loading_type: "barbell",
  tracking: "weight_reps",
});

describe("around the bar", () => {
  test("a lighter load stops at the bar, but carries on under it for a lifter already there", () => {
    const to = { loadingType: "barbell", gym: ez } as const;
    expect(lighterLoad(25, 0.1, to)).toBeNull();
    expect(lighterLoad(30, 0.2, to)).toBe(25);
    expect(lighterLoad(20, 0.2, to)).toBe(15);
  });

  test("a warm-up is never less than the bar", () => {
    const input = { reps: 5, loading_type: "barbell", tracking: "weight_reps", mechanic: "compound" } as const;
    const rest = { from_floor: false, warm: false, calibrating: false } as const;
    const sets = warmUpSets({ ...input, ...rest, working_lb: 55, gym: ez });
    expect(sets.map((set) => set.load_lb)).toEqual([25, 40]);
    expect(warmUpSets({ ...input, ...rest, working_lb: 90, gym: landmine }).map((set) => set.load_lb)).toEqual([
      35, 52.5, 70,
    ]);
  });

  test("the lightest load is the bar itself, or one small plate on a landmine", () => {
    const lift = { id: "lift", loading_type: "barbell", movement_pattern: "elbow_flexion" } as const;
    expect(lightestLoad(lift, ez)).toBe(25);
    expect(lightestLoad(lift, landmine)).toBe(2.5);
  });
});
