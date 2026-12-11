// get_readiness, and the readiness days other reads count: readiness-v1 from
// packages/training over the athlete's HRV, resting heart rate and sleep.
import { and, eq, gte, inArray, isNull, lte } from "drizzle-orm";
import type { GetReadinessOutput } from "@topset/schema/mcp/readPlan.ts";
import { BASELINE_WINDOW_DAYS, readiness } from "@topset/training/readiness.ts";
import type { MetricInput, ReadinessInputResult, ReadinessResult } from "@topset/training/readiness.ts";
import { addDays } from "@topset/training/weeks.ts";
import type { z } from "zod";
import { metrics } from "../db/metrics.ts";
import type { Caller, Deps } from "./caller.ts";
import { clock, num } from "./display.ts";
import { envelope, readContext } from "./readContext.ts";

const INPUTS = ["hrv_ms", "resting_hr_bpm", "sleep_min"] as const;
const NAMES = { hrv_ms: "HRV", resting_hr_bpm: "resting HR", sleep_min: "sleep" } as const;

/** HRV, resting HR and sleep from the baseline window before `from` through `to`, in one query. */
export async function loadMetrics(
  deps: Deps,
  caller: Caller,
  span: { from: string; to: string },
): Promise<MetricInput[]> {
  return deps.db
    .select({ type: metrics.type, value: metrics.value, local_date: metrics.localDate })
    .from(metrics)
    .where(
      and(
        eq(metrics.athleteId, caller.athleteId),
        inArray(metrics.type, [...INPUTS]),
        gte(metrics.localDate, addDays(span.from, -BASELINE_WINDOW_DAYS)),
        lte(metrics.localDate, span.to),
        isNull(metrics.deletedAt),
      ),
    );
}

/** Readiness for each day from `from` to `to`, oldest first, from one metrics query. */
export async function readinessDays(
  deps: Deps,
  caller: Caller,
  span: { from: string; to: string },
): Promise<ReadinessResult[]> {
  const rows = await loadMetrics(deps, caller, span);
  const results: ReadinessResult[] = [];
  for (let day = span.from; day <= span.to; day = addDays(day, 1)) {
    results.push(readiness(rows, day));
  }
  return results;
}

function inputDisplay(input: ReadinessInputResult): string {
  switch (input.metric) {
    case "hrv_ms": {
      return `HRV ${num(input.value)} ms (baseline ${num(input.baseline)})`;
    }
    case "resting_hr_bpm": {
      return `Resting HR ${num(input.value)} bpm (baseline ${num(input.baseline)})`;
    }
    case "sleep_min": {
      return `Sleep ${clock(Math.round(input.value))} (baseline ${clock(input.baseline)})`;
    }
  }
}

/** "HRV 14% under baseline". */
function reason(input: ReadinessInputResult): string {
  const side = input.delta_pct < 0 ? "under" : "over";
  return `${NAMES[input.metric]} ${Math.abs(input.delta_pct)}% ${side} baseline`;
}

function headlineFor(today: ReadinessResult, logged: boolean): string {
  if (!logged) {
    return "No readiness today: no HRV, resting HR or sleep has synced yet.";
  }
  if (today.score === null) {
    return `No readiness score yet: it needs 14 days of history and has ${today.baseline_days}.`;
  }
  const band = today.band.charAt(0).toUpperCase() + today.band.slice(1);
  const downs = today.inputs.filter((input) => input.effect === "down");
  const ups = today.inputs.filter((input) => input.effect === "up");
  const reasons = (downs.length > 0 ? downs : ups).map(reason);
  return reasons.length === 0
    ? `${band} today (${today.score}): everything near baseline.`
    : `${band} today (${today.score}): ${reasons.join(", ")}.`;
}

export async function readinessReport(
  deps: Deps,
  caller: Caller,
  input: { days: number },
): Promise<z.input<typeof GetReadinessOutput>> {
  const context = await readContext(deps, caller);
  const from = addDays(context.today, -(input.days - 1));
  const results = await readinessDays(deps, caller, { from, to: context.today });
  const today = results.at(-1);
  if (today === undefined) {
    throw new Error("readinessDays returns at least today");
  }
  const logged = today.inputs.length > 0 || today.baseline_days > 0;
  const caveats =
    today.score === null && logged ? [`Readiness starts after 14 days of data; ${today.baseline_days} so far.`] : [];
  return {
    ...envelope(context, { headline: headlineFor(today, logged), caveats }),
    today: logged
      ? {
          date: today.local_date,
          band: today.band,
          score: today.score,
          inputs: today.inputs.map((item) => ({ ...item, display: inputDisplay(item) })),
          source: null,
        }
      : null,
    days: results
      .slice(0, -1)
      .toReversed()
      .map((day) => ({ date: day.local_date, band: day.band, score: day.score })),
    baseline_days: today.baseline_days,
  };
}
