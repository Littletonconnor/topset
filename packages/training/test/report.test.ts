// Invariants for the progress-report math over a year of generated training.
import { describe, expect, test } from "vitest";
import { formatDelta, formatLb, formatSet } from "../src/display.ts";
import { liftHistory } from "../src/exposures.ts";
import { PR_KINDS } from "../src/prs.ts";
import { trainingSummary } from "../src/summary.ts";
import { e1rmTrend } from "../src/trend.ts";
import type { ExerciseInput, SessionInput } from "../src/types.ts";
import { indexCatalog } from "../src/volume.ts";
import { addDays } from "../src/weeks.ts";
import { readFileSync } from "node:fs";

const exercises = (
  JSON.parse(readFileSync(new URL("../../catalog/exercises.json", import.meta.url), "utf8")) as {
    exercises: ExerciseInput[];
  }
).exercises;
const catalog = indexCatalog(exercises);
const lifts = exercises
  .filter((e) => e.tracking === "weight_reps")
  .map((e) => e.id)
  .slice(0, 12);

/** Four sessions a week for a year, loads creeping up with some bad days. */
function year(): SessionInput[] {
  return Array.from({ length: 208 }, (_, i) => ({
    local_date: addDays("2026-01-05", Math.floor(i * 1.75)),
    status: "completed",
    day_key: `day-${i % 4}`,
    exercises: [0, 1, 2].map((j) => ({
      exercise_id: lifts[(i * 3 + j) % lifts.length] ?? "back-squat",
      sets: [0, 1, 2].map((k) => ({
        type: "working" as const,
        load_lb: 95 + 5 * Math.floor(i / 8) - (i % 7 === 0 ? 20 : 0),
        reps: 8 - k,
        rpe: [7, 8, 9, null][(i + k) % 4] ?? null,
      })),
    })),
  }));
}

describe("display", () => {
  test.each([
    [0, "0"],
    [999, "999"],
    [12_400, "12,400"],
    [1_234_567, "1,234,567"],
    [-9, "−9"],
  ])("formatLb(%d) = %s", (value, text) => {
    expect(formatLb(value)).toBe(text);
  });

  test("formatDelta uses a real minus sign and = for no change", () => {
    expect([formatDelta(6), formatDelta(-9), formatDelta(0)]).toEqual(["+6", "−9", "="]);
  });

  test("formatSet is house notation", () => {
    expect(formatSet({ load_lb: 315, reps: 5, rpe: 8 })).toBe("315 × 5 @ 8");
    expect(formatSet({ load_lb: 185, reps: 7, rpe: 8.5 })).toBe("185 × 7 @ 8.5");
    expect(formatSet({ load_lb: 225, reps: 3, rpe: null })).toBe("225 × 3");
    expect(formatSet({ load_lb: null, reps: 12, rpe: null })).toBe("× 12");
  });
});

const sessions = year();
const labelFor = (slope: number): string => {
  const rising = slope > 0 ? "up" : "down";
  return Math.abs(slope) < 1 ? "flat" : rising;
};
const history = [...liftHistory(sessions, catalog).values()];

describe("PRs over a year of training", () => {
  test("the first session of a lift is never a PR", () => {
    expect(history.filter((exposures) => (exposures[0]?.prs.length ?? 0) > 0)).toEqual([]);
  });

  test("PRs come in display order, and a volume PR never shares a day", () => {
    const kinds = history.flatMap((exposures) => exposures.map((e) => e.prs.map((pr) => pr.kind)));
    const misordered = kinds.filter((k) => k.join() !== PR_KINDS.filter((kind) => k.includes(kind)).join());
    const mixed = kinds.filter((k) => k.includes("volume") && k.length > 1);
    expect([misordered, mixed]).toEqual([[], []]);
  });

  test("an e1RM is a PR exactly when it beats every earlier session", () => {
    const wrong = history.flatMap((exposures) => {
      let best: number | null = null;
      return exposures.filter((e) => {
        const beats = e.e1rm_lb !== null && best !== null && e.e1rm_lb > best;
        if (e.e1rm_lb !== null) {
          best = Math.max(best ?? 0, e.e1rm_lb);
        }
        return beats !== e.prs.some((p) => p.kind === "e1rm");
      });
    });
    expect(wrong).toEqual([]);
  });

  test("a trend's label matches its slope", () => {
    const trends = history.flatMap((exposures) => {
      const points = exposures.flatMap((e) => (e.e1rm_lb === null ? [] : [{ week_of: e.week_of, e1rm_lb: e.e1rm_lb }]));
      const trend = e1rmTrend(points, exposures.length);
      return trend === null ? [] : [trend];
    });
    expect(trends.length).toBeGreaterThan(0);
    expect(trends.filter((t) => t.label !== labelFor(t.slope_lb_per_week))).toEqual([]);
  });
});

function weekSummary(week: number) {
  const from = addDays("2026-01-05", 7 * week);
  return trainingSummary({
    today: addDays(from, 7),
    period: { label: "Week", from, to: addDays(from, 6) },
    compare: { label: "Prior week", from: addDays(from, -7), to: addDays(from, -1), vs: "prior week" },
    sessions,
    catalog,
    planned: [],
    block: null,
    metrics: null,
    volume_by: "group",
    series: true,
  });
}

describe("weekly summaries over a year", () => {
  const summaries = Array.from({ length: 52 }, (_, week) => weekSummary(week));
  const figures = summaries.flatMap((s) => s.lifts);

  test("weekly e1RM is oldest first and at most 6 weeks", () => {
    const bad = figures.filter((lift) => {
      const weeks = (lift.e1rm_by_week ?? []).map((w) => w.week_of);
      return weeks.length > 6 || weeks.join() !== weeks.toSorted().join();
    });
    expect(bad).toEqual([]);
  });

  test("hard sets are whole or half sets, and no plan means no percent", () => {
    const rows = summaries.flatMap((s) => s.volume);
    expect(rows.filter((row) => (row.hard_sets * 2) % 1 !== 0)).toEqual([]);
    expect(summaries.filter((s) => s.adherence.pct !== null)).toEqual([]);
  });
});
