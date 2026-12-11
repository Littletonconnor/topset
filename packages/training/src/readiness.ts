import { addDays } from "./weeks.ts";

export const READINESS_ALGORITHM = "readiness-v1";
export const BASELINE_WINDOW_DAYS = 30;
export const MIN_BASELINE_DAYS = 14;

export type ReadinessMetric = "hrv_ms" | "resting_hr_bpm" | "sleep_min";

export interface MetricInput {
  readonly type: string;
  readonly value: number;
  /** The day it belongs to. Sleep counts toward the day you wake up. */
  readonly local_date: string;
}

/**
 * How each input moves the score. Higher HRV and more sleep are good; a higher
 * resting heart rate is bad. HRV gets the most weight because it reacts to
 * training stress the most.
 */
export const READINESS_INPUTS: readonly { metric: ReadinessMetric; direction: 1 | -1; weight: number }[] = [
  { metric: "hrv_ms", direction: 1, weight: 0.5 },
  { metric: "resting_hr_bpm", direction: -1, weight: 0.25 },
  { metric: "sleep_min", direction: 1, weight: 0.25 },
];

/** A normal day scores 75; each standard deviation of weighted change moves it 12.5. */
const NEUTRAL_SCORE = 75;
const POINTS_PER_SD = 12.5;
const MAX_SD = 3;
/** A very steady baseline can't make a tiny change look huge: spread is at least 5% of the mean. */
const MIN_SPREAD_PCT = 0.05;
const EFFECT_SD = 0.5;
export const GREEN_MIN = 70;
export const YELLOW_MIN = 50;

export interface ReadinessInputResult {
  readonly metric: ReadinessMetric;
  readonly value: number;
  readonly baseline: number;
  readonly delta_pct: number;
  readonly effect: "up" | "neutral" | "down";
}

export interface ReadinessResult {
  readonly local_date: string;
  readonly band: "green" | "yellow" | "red" | "none";
  readonly score: number | null;
  readonly inputs: readonly ReadinessInputResult[];
  readonly baseline_days: number;
  readonly algorithm: typeof READINESS_ALGORITHM;
}

export const mean = (xs: readonly number[]): number => xs.reduce((a, b) => a + b, 0) / xs.length;

function spread(xs: readonly number[], avg: number): number {
  const variance = xs.length < 2 ? 0 : xs.reduce((a, x) => a + (x - avg) ** 2, 0) / (xs.length - 1);
  return Math.max(Math.sqrt(variance), Math.abs(avg) * MIN_SPREAD_PCT);
}

/** Per metric, per day: the day's average (HRV arrives as many samples a day). */
function dailyValues(metrics: readonly MetricInput[], from: string, to: string): Map<string, Map<string, number[]>> {
  const byMetric = new Map<string, Map<string, number[]>>();
  for (const m of metrics) {
    if (m.local_date < from || m.local_date > to || !Number.isFinite(m.value)) {
      continue;
    }
    let days = byMetric.get(m.type);
    if (days === undefined) {
      byMetric.set(m.type, (days = new Map<string, number[]>()));
    }
    const list = days.get(m.local_date);
    if (list === undefined) {
      days.set(m.local_date, [m.value]);
    } else {
      list.push(m.value);
    }
  }
  return byMetric;
}

interface Scored {
  readonly baselineDays: readonly string[];
  readonly z: number;
  readonly result: ReadinessInputResult | null;
}

/** One input against its own baseline. No result without a value today and enough baseline days. */
function scoreInput(
  spec: (typeof READINESS_INPUTS)[number],
  days: ReadonlyMap<string, number[]>,
  localDate: string,
): Scored {
  const baselineDays = [...days.keys()].filter((day) => day !== localDate);
  const history = baselineDays.map((day) => mean(days.get(day) ?? []));
  const today = days.get(localDate);
  if (today === undefined || history.length < MIN_BASELINE_DAYS) {
    return { baselineDays, z: 0, result: null };
  }
  const value = mean(today);
  const baseline = mean(history);
  const z = Math.max(-MAX_SD, Math.min(MAX_SD, ((value - baseline) / spread(history, baseline)) * spec.direction));
  let effect: "up" | "down" | "neutral" = "neutral";
  if (z >= EFFECT_SD) {
    effect = "up";
  } else if (z <= -EFFECT_SD) {
    effect = "down";
  }
  const deltaPct = baseline === 0 ? 0 : Math.round(((value - baseline) / baseline) * 100);
  const result = {
    metric: spec.metric,
    value: Math.round(value * 10) / 10,
    baseline: Math.round(baseline),
    delta_pct: deltaPct,
    effect,
  } satisfies ReadinessInputResult;
  return { baselineDays, z, result };
}

/**
 * Readiness for one day: today's HRV, resting HR and sleep against your own
 * 30-day baseline (the 30 days before today). An input counts only with a
 * value today and at least 14 days of baseline. No usable input: band "none".
 */
export function readiness(metrics: readonly MetricInput[], localDate: string): ReadinessResult {
  const from = addDays(localDate, -BASELINE_WINDOW_DAYS);
  const byMetric = dailyValues(metrics, from, localDate);
  const baselineDates = new Set<string>();
  const inputs: ReadinessInputResult[] = [];
  let weighted = 0;
  let weights = 0;
  for (const spec of READINESS_INPUTS) {
    const days = byMetric.get(spec.metric);
    if (days === undefined) {
      continue;
    }
    const scored = scoreInput(spec, days, localDate);
    for (const day of scored.baselineDays) {
      baselineDates.add(day);
    }
    if (scored.result === null) {
      continue;
    }
    weighted += scored.z * spec.weight;
    weights += spec.weight;
    inputs.push(scored.result);
  }
  const baselineDays = Math.min(baselineDates.size, BASELINE_WINDOW_DAYS);
  if (weights === 0 || baselineDays < MIN_BASELINE_DAYS) {
    return {
      local_date: localDate,
      band: "none",
      score: null,
      inputs,
      baseline_days: baselineDays,
      algorithm: READINESS_ALGORITHM,
    };
  }
  const score = Math.round(Math.max(0, Math.min(100, NEUTRAL_SCORE + POINTS_PER_SD * (weighted / weights))));
  let band: "green" | "yellow" | "red" = "red";
  if (score >= GREEN_MIN) {
    band = "green";
  } else if (score >= YELLOW_MIN) {
    band = "yellow";
  }
  return { local_date: localDate, band, score, inputs, baseline_days: baselineDays, algorithm: READINESS_ALGORITHM };
}
