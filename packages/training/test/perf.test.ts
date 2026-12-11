// Instant is a core principle (rfc 0008). These budgets hold the math to it on
// any machine: they are pure-logic medians, far under what a person can notice.
import { describe, expect, test } from "vitest";
import { setE1rm } from "../src/e1rm.ts";
import { nextTarget } from "../src/progression/nextTarget.ts";
import { readiness } from "../src/readiness.ts";
import type { MetricInput } from "../src/readiness.ts";
import type { ExerciseInput, SessionInput } from "../src/types.ts";
import { indexCatalog, weeklyVolume } from "../src/volume.ts";
import { addDays } from "../src/weeks.ts";
import { readFileSync } from "node:fs";

function medianMs(run: () => unknown, times: number): number {
  const samples: number[] = [];
  for (let i = 0; i < times; i += 1) {
    const start = performance.now();
    run();
    samples.push(performance.now() - start);
  }
  samples.sort((a, b) => a - b);
  return samples[Math.floor(samples.length / 2)] ?? 0;
}

const exercises = (
  JSON.parse(readFileSync(new URL("../../catalog/exercises.json", import.meta.url), "utf8")) as {
    exercises: ExerciseInput[];
  }
).exercises;
const catalog = indexCatalog(exercises);

describe("budgets", () => {
  test("log a set: e1RM for one set ≤ 0.05 ms (the whole log-set path is budgeted 1 ms)", () => {
    const set = { type: "working", load_lb: 185, reps: 8, rpe: 8 } as const;
    const ex = { tracking: "weight_reps", loading_type: "barbell" } as const;
    expect(medianMs(() => setE1rm(set, ex), 1000)).toBeLessThan(0.05);
  });

  test("finish a workout: next targets for 8 slots ≤ 1 ms", () => {
    const sets = [1, 2, 3].map(() => ({ type: "working", load_lb: 185, reps: 8, rpe: 8 }) as const);
    const run = () => {
      for (let i = 0; i < 8; i += 1) {
        nextTarget({
          rule: { kind: "double" },
          prescription: {
            sets: 3,
            reps: { min: 6, max: 8 },
            rpe: { min: 7, max: 8 },
            target: { kind: "load", load_lb: 185 },
          },
          exercise: { loading_type: "barbell", tracking: "weight_reps" },
          history: [{ local_date: "2026-12-02", sets }],
        });
      }
    };
    expect(medianMs(run, 200)).toBeLessThan(1);
  });

  test("a year of training (208 sessions, ~4,000 sets) into weekly volume ≤ 10 ms", () => {
    const ids = exercises.filter((e) => e.tracking === "weight_reps").map((e) => e.id);
    const sessions: SessionInput[] = Array.from({ length: 208 }, (_, i) => ({
      local_date: addDays("2026-01-05", Math.floor(i * 1.75)),
      status: "completed",
      exercises: Array.from({ length: 6 }, (_unused, j) => ({
        exercise_id: ids[(i * 6 + j) % ids.length] ?? "barbell-bench-press",
        sets: Array.from({ length: 3 }, () => ({ type: "working", load_lb: 135, reps: 10, rpe: 8 }) as const),
      })),
    }));
    expect(medianMs(() => weeklyVolume(sessions, catalog), 20)).toBeLessThan(10);
  });

  test("readiness from a year of hourly HRV samples ≤ 5 ms", () => {
    const metrics: MetricInput[] = [];
    for (let d = 0; d < 365; d += 1) {
      for (let h = 0; h < 24; h += 1) {
        metrics.push({ type: "hrv_ms", value: 50 + ((d * 7 + h) % 13), local_date: addDays("2025-12-02", d) });
      }
    }
    expect(medianMs(() => readiness(metrics, "2026-12-01"), 20)).toBeLessThan(5);
  });
});
