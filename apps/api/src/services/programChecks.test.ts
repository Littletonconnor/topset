import { describe, expect, test } from "vitest";
import { ProgramDay, ProgramSpec } from "@topset/schema/program.ts";
import { programErrors } from "./programChecks.ts";

const spec = ProgramSpec.parse({
  name: "Split",
  goal: "muscle",
  weeks: 4,
  start_on: "2026-12-20",
  days: [
    {
      name: "Day 1",
      weekday: "sun",
      prescriptions: [{ exercise_id: "leg-extension", sets: 3, reps: null, target: { kind: "rpe" } }],
    },
  ],
});

const codes = (style: Record<string, unknown>): string[] => {
  const prescription = {
    slot_key: "d.1",
    exercise_id: "leg-extension",
    sets: 3,
    reps: { min: 10, max: 12 },
    target: { kind: "rpe" },
    ...style,
  };
  const day = ProgramDay.parse({ day_key: "d", name: "Day 1", weekday: null, prescriptions: [prescription] });
  return programErrors(spec, [day], { today: "2026-12-19", equipment: null }).map((f) => `${f.code} ${f.path}`);
};

describe("set style settings", () => {
  test("each style takes its own settings", () => {
    expect(codes({ scheme: "rest_pause", mini_sets: 2, pause_s: 15 })).toEqual([]);
    expect(codes({ scheme: "myo_reps", mini_sets: 5, pause_s: 5 })).toEqual([]);
    expect(codes({ scheme: "drop", mini_sets: 2, drop_pct: 20 })).toEqual([]);
  });

  test("a setting the scheme ignores is refused, not dropped", () => {
    expect(codes({ scheme: "straight", drop_pct: 30 })).toEqual(["style_mismatch days[0].prescriptions[0].drop_pct"]);
    expect(codes({ scheme: "drop", pause_s: 10 })).toEqual(["style_mismatch days[0].prescriptions[0].pause_s"]);
  });

  test("only myo-reps go past 3 mini sets", () => {
    expect(codes({ scheme: "rest_pause", mini_sets: 5 })).toEqual([
      "style_mismatch days[0].prescriptions[0].mini_sets",
    ]);
    expect(codes({ scheme: "drop", mini_sets: 4 })).toEqual(["style_mismatch days[0].prescriptions[0].mini_sets"]);
  });
});
