// The calculator's answers, in the words a visitor reads.
import { describe, expect, it } from "vitest";
import { platesFor } from "../src/parts/gyms.ts";
import { inOtherUnit, nextWorkout } from "../src/parts/nextWorkout.ts";
import type { LastWorkout, LiftKit } from "../src/parts/nextWorkout.ts";

const barbell: LiftKit = { loading: "barbell", mechanic: "compound", fromFloor: false };
const dumbbell: LiftKit = { loading: "dumbbell", mechanic: "isolation", fromFloor: false };
const machine: LiftKit = { loading: "machine", mechanic: "compound", fromFloor: false };

const bench = (changes: Partial<LastWorkout> = {}): LastWorkout => ({
  weight: 185,
  unit: "lb",
  reps: [8, 8, 8],
  aim: { min: 6, max: 8 },
  ...changes,
});

describe("nextWorkout", () => {
  it("goes up when every set reached the top, with its plates and warm-ups", () => {
    expect(nextWorkout(barbell, bench())).toEqual({
      weight: 190,
      unit: "lb",
      why: "You got 8 on every set, so it goes up 5 lb.",
      plates: [45, 25, 2.5],
      warmUps: [
        { weight: 45, reps: 10 },
        { weight: 75, reps: 5 },
        { weight: 110, reps: 4 },
        { weight: 150, reps: 3 },
      ],
      max: 235,
    });
  });

  it.each([
    [[10, 9, 8], 190, "You got 8 or more on every set, so it goes up 5 lb."],
    [[8, 7, 6], 185, "Same weight. Get 8 on every set, and it goes up."],
    [[8, 6, 5], 185, "Under 6 on a set, so stay here. If it keeps happening, go a little lighter."],
  ])("answers %j with %d lb", (reps, weight, why) => {
    expect(nextWorkout(barbell, bench({ reps }))).toMatchObject({ weight, why });
  });

  it("loads whole kilogram plates in a kilogram gym", () => {
    const next = nextWorkout(barbell, bench({ weight: 85, unit: "kg" }));
    expect(next).toMatchObject({ weight: 87.5, why: "You got 8 on every set, so it goes up 2.5 kg." });
    expect(next.plates).toEqual([25, 5, 2.5, 1.25]);
    expect(next.warmUps[0]).toEqual({ weight: 20, reps: 10 });
  });

  it("takes a big jump one set at a time, once the reps have earned it", () => {
    const raise = bench({ weight: 15, reps: [15, 15, 15], aim: { min: 12, max: 15 } });
    expect(nextWorkout(dumbbell, raise)).toMatchObject({
      weight: 15,
      plates: [],
      why: "Same weight, since the next one is a big jump. Get 18 on set 1 to try it.",
    });
    expect(nextWorkout(dumbbell, { ...raise, reps: [18, 15, 15] })).toMatchObject({
      weight: 20,
      why: "Only on set 1, since it’s a big jump. Keep 15 lb for the rest.",
    });
  });

  it("splits a leg press over both sides", () => {
    const press = bench({ weight: 270, reps: [12, 12, 12], aim: { min: 8, max: 12 } });
    expect(nextWorkout(machine, press)).toMatchObject({ weight: 275, plates: [45, 45, 45, 2.5] });
  });

  it("doesn't guess a max from sets too long to tell", () => {
    expect(nextWorkout(barbell, bench({ reps: [15, 15, 15], aim: { min: 12, max: 15 } })).max).toBeNull();
  });
});

it("changes units to the nearest weight that gym has", () => {
  expect(inOtherUnit(barbell, { weight: 225, unit: "lb" })).toBe(102.5);
  expect(inOtherUnit(barbell, { weight: 100, unit: "kg" })).toBe(220);
});

it("uses the biggest plates first", () => {
  expect(platesFor(90, "lb")).toEqual([45, 45]);
  expect(platesFor(0, "kg")).toEqual([]);
});
