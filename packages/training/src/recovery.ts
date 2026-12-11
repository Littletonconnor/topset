// Readiness across a period: one band a day for the report's strip or grid,
// and the count of green, yellow and red days.
import { BASELINE_WINDOW_DAYS, readiness } from "./readiness.ts";
import type { MetricInput, ReadinessResult } from "./readiness.ts";
import { addDays } from "./weeks.ts";

type Band = ReadinessResult["band"];

/** Each band's word. Status colours always carry one. */
export const READINESS_WORDS: Readonly<Record<Band, string>> = {
  green: "Recovered",
  yellow: "Take it steady",
  red: "Go lighter",
  none: "No data",
};

export interface ReadinessDay {
  readonly date: string;
  readonly band: Band;
  readonly score: number | null;
  readonly word: string;
}

export interface Recovery {
  readonly readiness_days: { readonly green: number; readonly yellow: number; readonly red: number };
  /** "4 green, 3 yellow". */
  readonly display: string;
  readonly days: readonly ReadinessDay[];
}

/** Readiness for each day from `from` to `to`. The metrics are narrowed once, then scored per day. */
export function readinessDays(metrics: readonly MetricInput[], from: string, to: string): ReadinessDay[] {
  const earliest = addDays(from, -BASELINE_WINDOW_DAYS);
  const relevant = metrics.filter((m) => m.local_date >= earliest && m.local_date <= to);
  const days: ReadinessDay[] = [];
  for (let date = from; date <= to; date = addDays(date, 1)) {
    const result = readiness(relevant, date);
    days.push({ date, band: result.band, score: result.score, word: READINESS_WORDS[result.band] });
  }
  return days;
}

/**
 * Readiness for a period up to `asOf`. null when no day has a band: no
 * health data, or under 14 days of it, and the caller's caveat says why.
 */
export function periodRecovery(
  metrics: readonly MetricInput[],
  span: { from: string; to: string },
  asOf: string,
): Recovery | null {
  const to = span.to < asOf ? span.to : asOf;
  if (to < span.from) {
    return null;
  }
  const days = readinessDays(metrics, span.from, to);
  const counts = { green: 0, yellow: 0, red: 0 };
  for (const day of days) {
    if (day.band !== "none") {
      counts[day.band] += 1;
    }
  }
  const parts = (["green", "yellow", "red"] as const).filter((b) => counts[b] > 0).map((b) => `${counts[b]} ${b}`);
  if (parts.length === 0) {
    return null;
  }
  return { readiness_days: counts, display: parts.join(", "), days };
}
