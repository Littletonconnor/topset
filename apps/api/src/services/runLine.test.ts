import { useDisplayUnit } from "@topset/training/units.ts";
import { afterEach, describe, expect, it } from "vitest";

import { runLine } from "./runLine.ts";

const set = (distance_m: number | null, duration_s: number | null) => ({ type: "working", distance_m, duration_s });

describe("runLine", () => {
  let restore: ReturnType<typeof useDisplayUnit> | null = null;
  afterEach(() => {
    if (restore) {
      useDisplayUnit(restore);
      restore = null;
    }
  });

  it("is null for a lift", () => {
    expect(runLine({ exercise_id: "barbell-bench-press", sets: [], run: null }, true)).toBeNull();
  });

  it("gives a walk its mile time too", () => {
    const walk = { exercise_id: "walk", sets: [set(3218.688, 1800)], run: null };
    expect(runLine(walk, false)).toEqual({ pace: "15:00 /mi", avg_bpm: null, max_bpm: null, effort: null });
  });

  it("gives the mile time and heart rate, with splits only on request", () => {
    const run = {
      avg_bpm: 150,
      max_bpm: 171,
      elevation_gain_m: null,
      splits: [
        { meters: 1609.344, seconds: 538, avg_bpm: 141 },
        { meters: 321.9, seconds: 101, avg_bpm: null },
      ],
    };
    const entry = { exercise_id: "outdoor-run", sets: [set(1931.244, 640)], run };
    expect(runLine(entry, false)).toEqual({ pace: "8:53 /mi", avg_bpm: 150, max_bpm: 171, effort: null });
    expect(runLine(entry, true)?.splits).toEqual(["Mile 1 · 8:58 · 141 bpm", "0.2 mi · 1:41"]);
  });

  it("gives a spin class its heart rate and how hard it felt, never a pace", () => {
    const run = { avg_bpm: 146, max_bpm: 171, elevation_gain_m: null, effort: "hard" as const, splits: [] };
    const zone_seconds = [120, 480, 900, 960, 240];
    const spin = { exercise_id: "spin-bike", sets: [set(20_000, 2700)], run };
    expect(runLine(spin, false)).toEqual({ pace: null, avg_bpm: 146, max_bpm: 171, effort: "hard" });
    expect(runLine({ ...spin, run: { ...run, zone_seconds } }, false)).toMatchObject({ zone_seconds });
  });

  it("reads per km for a lifter on kilograms, and no pace without a time", () => {
    restore = useDisplayUnit(() => "kg");
    const timed = { exercise_id: "treadmill-run", sets: [set(5000, 1500)], run: null };
    expect(runLine(timed, false)).toEqual({ pace: "5:00 /km", avg_bpm: null, max_bpm: null, effort: null });
    const untimed = { exercise_id: "treadmill-run", sets: [set(5000, null)], run: null };
    expect(runLine(untimed, false)?.pace).toBeNull();
  });
});
