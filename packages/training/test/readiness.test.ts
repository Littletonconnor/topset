import { describe, expect, test } from "vitest";
import { readiness } from "../src/readiness.ts";
import type { MetricInput } from "../src/readiness.ts";
import { addDays } from "../src/weeks.ts";

const today = "2026-12-02";

function history(type: string, values: (i: number) => number, days = 30): MetricInput[] {
  return Array.from({ length: days }, (_, i) => ({ type, value: values(i), local_date: addDays(today, -1 - i) }));
}

const baseline = [
  ...history("hrv_ms", (i) => (i % 2 === 0 ? 52 : 60)),
  ...history("resting_hr_bpm", (i) => (i % 2 === 0 ? 50 : 52)),
  ...history("sleep_min", (i) => (i % 2 === 0 ? 410 : 470)),
];

const withToday = (hrv: number, rhr = 51, sleep = 440): MetricInput[] => [
  ...baseline,
  { type: "hrv_ms", value: hrv, local_date: today },
  { type: "resting_hr_bpm", value: rhr, local_date: today },
  { type: "sleep_min", value: sleep, local_date: today },
];

describe("readiness", () => {
  test("higher HRV never lowers the score; higher resting HR never raises it", () => {
    let last = -1;
    for (let hrv = 30; hrv <= 80; hrv += 1) {
      const score = readiness(withToday(hrv), today).score ?? -1;
      expect(score).toBeGreaterThanOrEqual(last);
      last = score;
    }
    last = 101;
    for (let rhr = 44; rhr <= 62; rhr += 1) {
      const score = readiness(withToday(56, rhr), today).score ?? 101;
      expect(score).toBeLessThanOrEqual(last);
      last = score;
    }
  });

  test("score stays within 0–100 and the band matches it", () => {
    for (const [hrv, rhr, sleep] of [
      [10, 90, 60],
      [200, 30, 800],
      [56, 51, 440],
    ] as const) {
      const r = readiness(withToday(hrv, rhr, sleep), today);
      expect(r.score).toBeGreaterThanOrEqual(0);
      expect(r.score).toBeLessThanOrEqual(100);
      const score = r.score ?? 0;
      expect(r.band).toBe(["red", "yellow", "green"][Number(score >= 50) + Number(score >= 70)]);
    }
  });

  test("future data and other metric types are ignored", () => {
    const extra: MetricInput[] = [
      { type: "hrv_ms", value: 5, local_date: addDays(today, 1) },
      { type: "steps", value: 20_000, local_date: today },
    ];
    expect(readiness([...withToday(56), ...extra], today)).toEqual(readiness(withToday(56), today));
  });

  test("order of input doesn't matter", () => {
    const metrics = withToday(48, 54, 370);
    expect(readiness(metrics.toReversed(), today)).toEqual(readiness(metrics, today));
  });
});
