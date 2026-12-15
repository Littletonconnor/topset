import { describe, expect, test } from "vitest";
import { ProgramDay, ProgramSpec } from "@topset/schema/program.ts";
import { methodologyWarnings } from "./programMethodology.ts";

interface Slot {
  readonly id: string;
  readonly sets: number;
  readonly reps?: { min: number; max: number };
  readonly rpe?: { min: number; max: number };
}

const day = (name: string, slots: readonly Slot[]): ProgramDay =>
  ProgramDay.parse({
    day_key: name.toLowerCase(),
    name,
    weekday: null,
    prescriptions: slots.map((s, i) => ({
      slot_key: `${name.toLowerCase()}.${i + 1}`,
      exercise_id: s.id,
      sets: s.sets,
      reps: s.reps ?? { min: 8, max: 10 },
      rpe: s.rpe ?? { min: 7, max: 8 },
      target: { kind: "rpe" },
    })),
  });

const spec = (days: readonly ProgramDay[], extra: Partial<ProgramSpec> = {}): ProgramSpec =>
  ProgramSpec.parse({ name: "Block", goal: "muscle", weeks: 5, days, ...extra });

const codes = (s: ProgramSpec, days: readonly ProgramDay[]) => methodologyWarnings(s, days).map((f) => f.code);

const upper = day("Upper", [
  { id: "barbell-bench-press", sets: 3 },
  { id: "dumbbell-fly", sets: 3 },
]);
const lower = day("Lower", [
  { id: "back-squat", sets: 3 },
  { id: "leg-extension", sets: 3 },
]);

describe("methodology warnings", () => {
  test("a sensible upper/lower twice a week has none", () => {
    const days = [upper, lower, upper, lower];
    expect(codes(spec(days), days)).toEqual([]);
  });

  test("12 chest sets in one session", () => {
    const push = day("Push", [
      { id: "barbell-bench-press", sets: 4 },
      { id: "incline-barbell-bench-press", sets: 4 },
      { id: "dumbbell-fly", sets: 4 },
    ]);
    const days = [push, lower, push];
    const found = methodologyWarnings(spec(days), days);
    expect(found).toContainEqual({
      code: "session_volume_high",
      path: "days[0]",
      message: "Push gives chest 12 hard sets. Up to 10 a session works best; move the rest to another day.",
    });
  });

  test("a muscle with 6 or more sets trained on one day only", () => {
    const chestDay = day("Chest", [
      { id: "barbell-bench-press", sets: 3 },
      { id: "dumbbell-fly", sets: 3 },
    ]);
    const days = [chestDay, lower];
    const found = methodologyWarnings(spec(days), days);
    expect(found).toContainEqual({
      code: "frequency_low",
      path: "days",
      message: "chest gets 6 hard sets on 1 day a week. Spread them over 2 days or more.",
    });
  });

  test("half-set credits read as halves, never float noise", () => {
    const bench = day("Bench", [
      { id: "barbell-bench-press", sets: 7 },
      { id: "dumbbell-bench-press", sets: 6 },
    ]);
    const days = [bench, lower];
    const messages = methodologyWarnings(spec(days), days).map((f) => f.message);
    expect(messages).toContain("front delts gets 6.5 hard sets on 1 day a week. Spread them over 2 days or more.");
  });
});

describe("volume is judged per muscle", () => {
  test("biceps and triceps in one session are two muscles, not 12 arm sets", () => {
    const arms = day("Arms", [
      { id: "barbell-curl", sets: 6 },
      { id: "overhead-cable-triceps-extension", sets: 6 },
    ]);
    const days = [arms, lower, arms, lower];
    expect(codes(spec(days), days)).not.toContain("session_volume_high");
  });

  test("upper chest is chest: flat and incline add up", () => {
    const push = day("Push", [
      { id: "barbell-bench-press", sets: 6 },
      { id: "incline-barbell-bench-press", sets: 6 },
    ]);
    const days = [push, lower, push, lower];
    const found = methodologyWarnings(spec(days), days);
    expect(found).toContainEqual({
      code: "session_volume_high",
      path: "days[0]",
      message: "Push gives chest 12 hard sets. Up to 10 a session works best; move the rest to another day.",
    });
  });

  test("more than 20 sets a week for one muscle", () => {
    const quads = day("Legs", [
      { id: "back-squat", sets: 4 },
      { id: "leg-extension", sets: 4 },
    ]);
    const days = [quads, quads, quads];
    const found = methodologyWarnings(spec(days), days);
    expect(found).toContainEqual({
      code: "weekly_volume_high",
      path: "days",
      message: "quads gets 24 hard sets a week. Up to 20 grows it nearly as well in less time.",
    });
  });

  test("a group worked directly with fewer than 4 sets a week; helper-only work is not judged", () => {
    const thin = day("Full", [
      { id: "barbell-bench-press", sets: 3 },
      { id: "back-squat", sets: 3 },
      { id: "standing-calf-raise", sets: 2 },
    ]);
    const days = [thin];
    const found = methodologyWarnings(spec(days), days).filter((f) => f.code === "weekly_volume_low");
    expect(found.map((f) => f.message)).toEqual([
      "chest gets 3 hard sets a week. 4 or more is the least that reliably grows it.",
      "glutes gets 3 hard sets a week. 4 or more is the least that reliably grows it.",
      "quads gets 3 hard sets a week. 4 or more is the least that reliably grows it.",
      "calves gets 2 hard sets a week. 4 or more is the least that reliably grows it.",
    ]);
  });
});

describe("prescription and block warnings", () => {
  test("reps outside 5–30, unless the goal is strength", () => {
    const heavy = day("Heavy", [{ id: "back-squat", sets: 3, reps: { min: 3, max: 5 } }]);
    const days = [heavy, heavy];
    expect(codes(spec(days), days)).toContain("reps_outside_window");
    expect(codes(spec(days, { goal: "strength" }), days)).not.toContain("reps_outside_window");
  });

  test("RPE 10 on a barbell compound, not on isolation", () => {
    const hard = day("Hard", [
      { id: "back-squat", sets: 3, rpe: { min: 9, max: 10 } },
      { id: "leg-extension", sets: 3, rpe: { min: 9, max: 10 } },
    ]);
    const days = [hard, hard];
    const found = methodologyWarnings(spec(days), days).filter((f) => f.code === "rpe_10_barbell");
    expect(found.map((f) => f.path)).toEqual(["days[0].prescriptions[0].rpe", "days[1].prescriptions[0].rpe"]);
  });

  test("more than 5 weeks with no deload", () => {
    const days = [upper, lower, upper, lower];
    expect(codes(spec(days, { weeks: 8 }), days)).toEqual(["no_deload"]);
    expect(codes(spec(days, { weeks: 8, deload: { weeks: [5], sets_delta: -1, load_pct: -10 } }), days)).toEqual([]);
  });
});
