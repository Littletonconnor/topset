// get_body: the lifter's body weight, body fat and measurements over time, from
// what they typed into Topset and what Apple Health sent. Topset computes every
// average and change (packages/training's bodyTrend); the AI quotes them.
import { and, eq, gte, inArray, isNull } from "drizzle-orm";
import { BODY_TYPES } from "@topset/schema/body.ts";
import type { BodyMetricType } from "@topset/schema/body.ts";
import type { GetBodyInput, GetBodyOutput } from "@topset/schema/mcp/readBody.ts";
import { CHANGE_DAYS, bodyTrend } from "@topset/training/bodyTrend.ts";
import type { BodyTrend } from "@topset/training/bodyTrend.ts";
import { displayUnit } from "@topset/training/units.ts";
import { addDays, weekStart } from "@topset/training/weeks.ts";
import type { z } from "zod";
import { dataSources, metrics } from "../db/metrics.ts";
import { BODY_NAMES, bodyChangeText, bodyText, lengthUnit } from "./bodyText.ts";
import type { Caller, Deps } from "./caller.ts";
import { envelope, readContext } from "./readContext.ts";

type Output = z.input<typeof GetBodyOutput>;
type Series = Output["series"][number];

interface Row {
  readonly type: BodyMetricType;
  readonly value: number;
  readonly date: string;
  readonly measuredAt: Date;
  readonly provider: string;
}

/** Weigh-ins in 2 weeks under which the average still moves with each one. */
const STEADY_WEIGH_INS = 3;

async function loadRows(deps: Deps, caller: Caller, from: string): Promise<Row[]> {
  const rows = await deps.db
    .select({
      type: metrics.type,
      value: metrics.value,
      date: metrics.localDate,
      measuredAt: metrics.measuredAt,
      provider: dataSources.provider,
    })
    .from(metrics)
    .innerJoin(dataSources, and(eq(dataSources.athleteId, metrics.athleteId), eq(dataSources.id, metrics.sourceId)))
    .where(
      and(
        eq(metrics.athleteId, caller.athleteId),
        inArray(metrics.type, [...BODY_TYPES]),
        gte(metrics.localDate, from),
        isNull(metrics.deletedAt),
      ),
    );
  return rows.flatMap((row) => (isBody(row.type) ? [{ ...row, type: row.type }] : []));
}

const BODY_SET: ReadonlySet<string> = new Set(BODY_TYPES);

function isBody(type: string): type is BodyMetricType {
  return BODY_SET.has(type);
}

/** One entry a day: when Topset and Apple Health both have the day, the later reading wins. */
function oneADay(rows: readonly Row[]): Row[] {
  const byDay = new Map<string, Row>();
  for (const row of rows) {
    const kept = byDay.get(row.date);
    if (kept === undefined || row.measuredAt > kept.measuredAt) {
      byDay.set(row.date, row);
    }
  }
  return [...byDay.values()].toSorted((a, b) => b.date.localeCompare(a.date));
}

function sourceOf(provider: string): "apple_health" | "topset" {
  return provider === "apple_health" ? "apple_health" : "topset";
}

function entryOf(row: Row) {
  return {
    date: row.date,
    value: row.value,
    display: bodyText(row.type, row.value),
    source: sourceOf(row.provider),
  };
}

function seriesOf(type: BodyMetricType, rows: readonly Row[], from: string): Series | null {
  const days = oneADay(rows);
  const latestRow = days[0];
  const trend: BodyTrend | null = bodyTrend(days.map((row) => ({ local_date: row.date, value: row.value })));
  if (trend === null || latestRow === undefined) {
    return null;
  }
  const shown = days.filter((row) => row.date >= from);
  return {
    type,
    name: BODY_NAMES[type],
    latest: entryOf(latestRow),
    average_7d: trend.average_7d,
    average_7d_display: bodyText(type, trend.average_7d),
    change_4w: trend.change_4w,
    change_display: trend.change_4w === null ? null : bodyChangeText(type, trend.change_4w),
    weeks: trend.weeks
      .filter((week) => week.week_of >= weekStart(from))
      .map((week) => ({
        week_of: week.week_of,
        average: week.average,
        display: bodyText(type, week.average),
        entries: week.entries,
      })),
    entries: shown.map(entryOf),
  };
}

function headlineOf(series: readonly Series[]): string {
  if (series.length === 0) {
    return "No body weight or measurements logged yet.";
  }
  return series
    .slice(0, 2)
    .map((one) =>
      one.type === "bodyweight_lb"
        ? `Weight ${one.average_7d_display} (7-day average)${one.change_display === null ? "" : `, ${one.change_display}`}.`
        : `${one.name} ${one.latest.display}.`,
    )
    .join(" ");
}

function caveatsOf(series: readonly Series[], today: string): string[] {
  const weight = series.find((one) => one.type === "bodyweight_lb");
  if (weight === undefined) {
    return [];
  }
  const recent = weight.entries.filter((entry) => entry.date > addDays(today, -14)).length;
  return recent < STEADY_WEIGH_INS
    ? [`${recent} weigh-ins in the last 2 weeks: the average still moves with each one.`]
    : [];
}

export async function getBody(deps: Deps, caller: Caller, input: z.output<typeof GetBodyInput>): Promise<Output> {
  const context = await readContext(deps, caller);
  const from = addDays(weekStart(context.today), -7 * (input.weeks - 1));
  // The 4-week change reads a week that may sit before the window.
  const rows = await loadRows(deps, caller, addDays(from, -(CHANGE_DAYS + 7)));
  const series = BODY_TYPES.flatMap((type) => {
    const one = seriesOf(
      type,
      rows.filter((row) => row.type === type),
      from,
    );
    return one === null || one.entries.length === 0 ? [] : [one];
  });
  return {
    ...envelope(context, { headline: headlineOf(series), caveats: caveatsOf(series, context.today) }),
    units: { weight: displayUnit(), length: lengthUnit() },
    series,
  };
}
