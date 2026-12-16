// Instant is a core principle (rfc 0008). These budgets hold the math to it on
// any machine: each is the fastest of several runs of pure logic, far under what a person can notice.
import { describe, expect, test } from "vitest";
import { formatSet } from "../src/display.ts";
import { calibrateMany } from "../src/calibration/firstLoad.ts";
import type { CalibrationExercise } from "../src/calibration/types.ts";
import { setE1rm } from "../src/e1rm.ts";
import type { Exposure } from "../src/progression/types.ts";
import { nextTarget } from "../src/progression/nextTarget.ts";
import { pace } from "../src/progression/pace.ts";
import { readiness } from "../src/readiness.ts";
import type { MetricInput } from "../src/readiness.ts";
import { NameIndex } from "../src/exerciseNameIndex.ts";
import { trainingSummary } from "../src/summary.ts";
import type { SummaryInput } from "../src/summary.ts";
import type { ExerciseInput, SessionInput } from "../src/types.ts";
import { indexCatalog, weeklyVolume } from "../src/volume.ts";
import { useDisplayUnit } from "../src/units.ts";
import { addDays } from "../src/weeks.ts";
import { readFileSync } from "node:fs";

/**
 * The fastest of `times` runs after one untimed, in milliseconds. The code's own cost is the floor of every run; a
 * shared runner, or the other packages' tests running beside these, only add to a run, so a median measured them as
 * often as the code. Slower code slows every run, the fastest too.
 */
function fastestMs(run: () => unknown, times: number): number {
  run();
  let fastest = Number.POSITIVE_INFINITY;
  for (let i = 0; i < times; i += 1) {
    const start = performance.now();
    run();
    fastest = Math.min(fastest, performance.now() - start);
  }
  return fastest;
}

const exercises = (
  JSON.parse(readFileSync(new URL("../../catalog/exercises.json", import.meta.url), "utf8")) as {
    exercises: ExerciseInput[];
  }
).exercises;
const catalog = indexCatalog(exercises);

function yearOfSessions(): SessionInput[] {
  const ids = exercises.filter((e) => e.tracking === "weight_reps").map((e) => e.id);
  return Array.from({ length: 208 }, (_, i) => ({
    local_date: addDays("2026-01-05", Math.floor(i * 1.75)),
    status: "completed",
    day_key: `day-${i % 4}`,
    exercises: Array.from({ length: 6 }, (_unused, j) => ({
      exercise_id: ids[(i * 6 + j) % 40] ?? "barbell-bench-press",
      sets: Array.from(
        { length: 3 },
        (_s, k) => ({ type: "working", load_lb: 135 + (i % 9) * 5, reps: 10 - k, rpe: 8 }) as const,
      ),
    })),
  }));
}

function hourlyHrv(from = "2026-01-01"): MetricInput[] {
  const metrics: MetricInput[] = [];
  for (let d = 0; d < 365; d += 1) {
    for (let h = 0; h < 24; h += 1) {
      metrics.push({ type: "hrv_ms", value: 50 + ((d * 7 + h) % 13), local_date: addDays(from, d) });
    }
  }
  return metrics;
}

/** A period of the generated year, with four planned days a week and, for a block, its health data. */
function reportInput(period: { from: string; to: string }, block: SummaryInput["block"]): SummaryInput {
  const planned = Array.from({ length: 52 * 4 }, (_, i) => ({
    local_date: addDays("2026-01-05", 7 * Math.floor(i / 4) + ([0, 2, 3, 5][i % 4] ?? 0)),
    day_key: `day-${i % 4}`,
    name: `Day ${(i % 4) + 1}`,
    sets_planned: 18,
  }));
  return {
    today: "2026-12-28",
    period: { label: "Period", ...period },
    compare: { label: "Prior", from: addDays(period.from, -7), to: addDays(period.from, -1), vs: "prior week" },
    sessions: yearOfSessions(),
    catalog,
    planned,
    block,
    metrics: block === null ? null : hourlyHrv(),
    volume_by: "group",
    series: true,
  };
}

describe("budgets", () => {
  test("log a set: e1RM for one set ≤ 0.05 ms (the whole log-set path is budgeted 1 ms)", () => {
    const set = { type: "working", load_lb: 185, reps: 8, rpe: 8 } as const;
    const ex = { tracking: "weight_reps", loading_type: "barbell" } as const;
    expect(fastestMs(() => setE1rm(set, ex), 1000)).toBeLessThan(0.05);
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
    expect(fastestMs(run, 200)).toBeLessThan(1);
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
    expect(fastestMs(() => weeklyVolume(sessions, catalog), 20)).toBeLessThan(10);
  });

  test("a weekly check-in with series over a year of history (208 sessions) ≤ 10 ms", () => {
    const input = reportInput({ from: "2026-12-21", to: "2026-12-27" }, null);
    expect(fastestMs(() => trainingSummary(input), 20)).toBeLessThan(10);
  });

  test("a 12-week block review with series and a year of hourly HRV ≤ 25 ms", () => {
    const block = { start: "2026-10-05", weeks: 12, deload_weeks: [6, 12] };
    const input = reportInput({ from: "2026-10-05", to: "2026-12-27" }, block);
    expect(fastestMs(() => trainingSummary(input), 10)).toBeLessThan(25);
  });

  test("readiness from a year of hourly HRV samples ≤ 5 ms", () => {
    const metrics = hourlyHrv("2025-12-02");
    expect(fastestMs(() => readiness(metrics, "2026-12-01"), 20)).toBeLessThan(5);
  });
});

describe("display budgets", () => {
  test("10,000 loads into display strings in kilograms ≤ 10 ms", () => {
    useDisplayUnit(() => "kg");
    try {
      const loads = Array.from({ length: 10_000 }, (_, i) => 45 + (i % 400) * 1.25);
      expect(fastestMs(() => loads.map((load) => formatSet({ load_lb: load, reps: 5, rpe: 8 })), 20)).toBeLessThan(10);
    } finally {
      useDisplayUnit(() => "lb");
    }
  });
});

describe("exercise names", () => {
  test("ranking another app's exercise name against the whole catalog ≤ 2 ms", () => {
    const named = JSON.parse(readFileSync(new URL("../../catalog/exercises.json", import.meta.url), "utf8")) as {
      exercises: { name: string; aliases: string[]; equipment: string[] }[];
    };
    const index = new NameIndex(named.exercises);
    expect(fastestMs(() => index.rank("Overhead Triceps Extension (Rope)"), 50)).toBeLessThan(2);
  });
});

describe("calibration budgets", () => {
  test("calibration for 40 lifts over a year of history (208 sessions) ≤ 10 ms, warmed up", () => {
    const histories: Record<string, Exposure[]> = {};
    for (const session of yearOfSessions().toReversed()) {
      for (const done of session.exercises) {
        (histories[done.exercise_id] ??= []).push({ local_date: session.local_date, sets: done.sets });
      }
    }
    const byId = new Map(exercises.map((e) => [e.id, e]));
    const exercise = (id: string): CalibrationExercise | undefined => {
      const found = byId.get(id);
      return found === undefined ? undefined : { ...found, mechanic: "compound", movement_pattern: "push_horizontal" };
    };
    const lifter = { experience: "intermediate", sex: "male", bodyweight_lb: 185, near_failure_sessions: 6 } as const;
    const run = () => calibrateMany(Object.keys(histories), { lifter, as_of: "2026-12-31", histories, exercise });
    run();
    expect(fastestMs(run, 50)).toBeLessThan(10);
  });
});

describe("pace budgets", () => {
  test("pace for 40 lifts from their last 10 sessions each ≤ 1 ms", () => {
    const points = Array.from({ length: 10 }, (_, i) => ({
      local_date: addDays("2026-12-31", -4 * i),
      e1rm_lb: 300 - i,
    }));
    const run = () => {
      for (let lift = 0; lift < 40; lift += 1) {
        pace({ points, experience: "intermediate", mechanic: "compound" });
      }
    };
    expect(fastestMs(run, 50)).toBeLessThan(1);
  });
});
