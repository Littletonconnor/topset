// Resolves an insight's figure references to Topset's own numbers, the way
// save_report does for reports: one training summary per period named, and
// the health metrics when the connection may read them. The result is frozen
// on the insight, and its words may quote only these numbers.
import type { FigureRef, InsightFigure } from "@topset/schema/insightParts.ts";
import type { MetricInput } from "@topset/training/readiness.ts";
import { addDays } from "@topset/training/weeks.ts";
import type { Caller, Deps } from "./caller.ts";
import { hasScope } from "./caller.ts";
import { exerciseById } from "./catalog.ts";
import { num, plural, signed } from "./display.ts";
import { failure, isFailure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { loadMetrics } from "./readiness.ts";
import { loadTrainingSummary } from "./trainingSummary.ts";
import type { LoadedSummary } from "./trainingSummary.ts";

type Span = InsightFigure["period"];

const GROUP_NAMES: Readonly<Record<string, string>> = { back: "Back", chest: "Chest", legs: "Legs" };
const title = (key: string) => GROUP_NAMES[key] ?? key.charAt(0).toUpperCase() + key.slice(1).replaceAll("_", " ");

function changeOf(value: number | null, prior: number | null, unit: string): string | null {
  if (value === null || prior === null) {
    return null;
  }
  const delta = Math.round((value - prior) * 10) / 10;
  return delta === 0 ? "Same" : `${signed(delta)} ${unit}`;
}

const pounds = (value: number | null) => (value === null ? null : { value, display: `${num(value)} lb` });

const priorOf = (value: number, change: number | null): number | null => (change === null ? null : value - change);

function e1rmFigure(ref: FigureRef, loaded: LoadedSummary, span: Span): InsightFigure | Failure {
  const id = ref.exercise_id;
  const name = exerciseById(id ?? "")?.name ?? id;
  const lift = loaded.summary.lifts.find((item) => item.exercise_id === id && item.e1rm !== null);
  if (lift?.e1rm === undefined || lift.e1rm === null) {
    return failure("unknown_lift", {
      message: `${name} has no estimated max in ${span.label.toLowerCase()}.`,
      fix: "Name a lift trained in the period, or pick a longer period such as this_block.",
    });
  }
  const { value_lb, change_lb } = lift.e1rm;
  const prior = priorOf(value_lb, ref.compare === "none" ? null : change_lb);
  return {
    metric: "e1rm",
    label: `Est. 1RM · ${name}`,
    period: span,
    value: value_lb,
    display: `${num(value_lb)} lb`,
    prior: pounds(prior),
    detail: `Top set ${lift.top_set.display}`,
    change_display: changeOf(value_lb, prior, "lb"),
    series: (lift.e1rm_by_week ?? []).slice(-12).map((week) => ({ date: week.week_of, value: week.e1rm_lb })),
  };
}

function setsFigure(ref: FigureRef, loaded: LoadedSummary, span: Span): InsightFigure {
  const rows = loaded.summary.volume.filter((row) => ref.muscle_group === undefined || row.key === ref.muscle_group);
  const value = rows.reduce((sum, row) => sum + row.hard_sets, 0);
  const priors = rows.map((row) => row.prior);
  const prior =
    ref.compare === "none" || priors.includes(null) ? null : priors.reduce<number>((a, b) => a + (b ?? 0), 0);
  const label = ref.muscle_group === undefined ? "Hard sets" : `Hard sets · ${title(ref.muscle_group)}`;
  return {
    metric: "hard_sets",
    label,
    period: span,
    value,
    display: plural(value, "set"),
    detail: rows.length === 1 && rows[0]?.target !== null ? `Target ${rows[0]?.target ?? ""}` : null,
    prior: prior === null ? null : { value: prior, display: plural(prior, "set") },
    change_display: changeOf(value, prior, "sets"),
    series: [],
  };
}

function countFigure(ref: FigureRef, loaded: LoadedSummary, span: Span): InsightFigure {
  if (ref.metric === "records") {
    const value = loaded.summary.prs.length;
    return {
      metric: "records",
      label: "Records",
      period: span,
      value,
      display: plural(value, "record"),
      prior: null,
      detail: null,
      change_display: null,
      series: [],
    };
  }
  const { sessions_done, sessions_planned } = loaded.summary.adherence;
  const display = sessions_planned > 0 ? `${sessions_done} of ${sessions_planned}` : plural(sessions_done, "session");
  return {
    metric: "sessions",
    label: "Sessions",
    period: span,
    value: sessions_done,
    display,
    prior: null,
    detail: null,
    change_display: null,
    series: [],
  };
}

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

async function healthFigure(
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

async function figureOf(deps: Deps, caller: Caller, { ref, loaded }: { ref: FigureRef; loaded: LoadedSummary }) {
  const span = { label: loaded.summary.period.label, from: loaded.summary.period.from, to: loaded.summary.period.to };
  switch (ref.metric) {
    case "e1rm": {
      return e1rmFigure(ref, loaded, span);
    }
    case "hard_sets": {
      return setsFigure(ref, loaded, span);
    }
    case "sleep":
    case "hrv": {
      return healthFigure(deps, caller, { ref, span });
    }
    case "sessions":
    case "records": {
      return countFigure(ref, loaded, span);
    }
  }
}

const keyOf = (ref: FigureRef) => `${ref.period}:${ref.compare}`;

/** Each reference resolved, in order, or the first one that can't be. */
export async function resolveFigures(
  deps: Deps,
  caller: Caller,
  refs: readonly FigureRef[],
): Promise<InsightFigure[] | Failure> {
  const firsts = new Map(refs.map((ref) => [keyOf(ref), ref]));
  const loads = await Promise.all(
    [...firsts].map(async ([key, { period, compare }]) => {
      const loaded = await loadTrainingSummary(deps, caller, {
        period,
        compare_to: compare,
        volume_by: "group",
        series: true,
      });
      return [key, loaded] as const;
    }),
  );
  const byKey = new Map(loads);
  const failed = loads.map(([, loaded]) => loaded).find(isFailure);
  if (failed !== undefined) {
    return failed;
  }
  const figures = await Promise.all(
    refs.map(async (ref) => {
      const loaded = byKey.get(keyOf(ref));
      return loaded === undefined || isFailure(loaded)
        ? failure("not_found", { message: "No figures.", fix: "Try again." })
        : figureOf(deps, caller, { ref, loaded });
    }),
  );
  const refused = figures.find(isFailure);
  return refused ?? figures.filter((figure): figure is InsightFigure => !isFailure(figure));
}
