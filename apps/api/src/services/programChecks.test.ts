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
  return programErrors(spec, [day], { today: "2026-12-19" }).map((f) => `${f.code} ${f.path}`);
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

describe("a weight for each set", () => {
  const reps = { min: 5, max: 5 };
  const percent = { kind: "pct_e1rm", pct: 85, max_lb: 200 };
  const by_set = [
    { reps, pct: 65 },
    { reps, pct: 85 },
  ];

  test("each set has a weight of the target's kind, and straight sets", () => {
    expect(codes({ sets: 2, target: percent, by_set })).toEqual([]);
    expect(codes({ sets: 2, by_set })).toEqual(["by_set_target days[0].prescriptions[0].target"]);
    expect(codes({ sets: 2, target: { kind: "load", load_lb: 100 }, by_set })).toEqual([
      "by_set_weight days[0].prescriptions[0].by_set",
    ]);
    expect(codes({ sets: 2, target: percent, by_set, scheme: "top_backoff", backoff_pct: 10 })).toEqual([
      "by_set_scheme days[0].prescriptions[0].scheme",
    ]);
  });

  test("a later week's sets are percents", () => {
    const by_week = [
      {
        week: 2,
        by_set: [
          { reps, load_lb: 100 },
          { reps, load_lb: 120 },
        ],
      },
    ];
    expect(codes({ sets: 2, target: { kind: "load", load_lb: 120 }, by_week })).toEqual([
      "load_by_week days[0].prescriptions[0].by_week[0].by_set",
    ]);
  });
});
