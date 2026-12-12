// Sleep and HRV figures for an insight: the period's average from the health
// metrics Topset stores, beside the same span before it.
import type { FigureRef, InsightFigure } from "@topset/schema/insightParts.ts";
import type { MetricInput } from "@topset/training/readiness.ts";
import { addDays } from "@topset/training/weeks.ts";
import type { Caller, Deps } from "./caller.ts";
import { hasScope } from "./caller.ts";
import { changeOf, num } from "./display.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { loadMetrics } from "./readiness.ts";

type Span = InsightFigure["period"];

/** "7h 40m" from minutes. */
function hours(minutes: number): string {
  const whole = Math.round(minutes);
  return `${Math.floor(whole / 60)}h ${String(whole % 60).padStart(2, "0")}m`;
}

function average(rows: readonly MetricInput[], type: string, span: { from: string; to: string }): number | null {
  const values = rows
    .filter((row) => row.type === type && row.local_date >= span.from && row.local_date <= span.to)
    .map((row) => row.value);
  return values.length === 0 ? null : values.reduce((a, b) => a + b, 0) / values.length;
}

export async function healthFigure(
  deps: Deps,
  caller: Caller,
  { ref, span }: { ref: FigureRef; span: Span },
): Promise<InsightFigure | Failure> {
  if (!hasScope(caller, "health:read")) {
    return failure("scope_missing", {
      message: "Sleep and HRV need health:read.",
      fix: "Leave sleep and hrv figures out.",
    });
  }
  const days = Math.round((Date.parse(span.to) - Date.parse(span.from)) / 86_400_000) + 1;
  const priorFrom = addDays(span.from, -days);
  const rows = await loadMetrics(deps, caller, { from: priorFrom, to: span.to });
  const type = ref.metric === "sleep" ? "sleep_min" : "hrv_ms";
  const value = average(rows, type, span);
  const prior = ref.compare === "none" ? null : average(rows, type, { from: priorFrom, to: addDays(span.from, -1) });
  const show = (v: number) => (ref.metric === "sleep" ? hours(v) : `${num(Math.round(v))} ms`);
  if (value === null) {
    return failure("not_found", { message: `No ${ref.metric} in ${span.label.toLowerCase()}.`, fix: "Leave it out." });
  }
  const label = ref.metric === "sleep" ? "Sleep · average" : "HRV · average";
  const unit = ref.metric === "sleep" ? "min" : "ms";
  return {
    metric: ref.metric,
    label,
    period: span,
    value: Math.round(value),
    display: show(value),
    prior: prior === null ? null : { value: Math.round(prior), display: show(prior) },
    detail: null,
    change_display: changeOf(Math.round(value), prior === null ? null : Math.round(prior), unit),
    series: [],
  };
}
