// Everything get_training_summary and save_report need for a period, in one
// pass over the history: adherence, tonnage, lifts, hard sets, PRs, recovery,
// and with series the weekly data the report charts draw. The server shapes
// these into the MCP contract; an AI only ever quotes them.
import { adherence } from "./adherence.ts";
import type { Adherence, PlannedSessionInput } from "./adherence.ts";
import { blockWeeks } from "./block.ts";
import type { BlockWeek } from "./block.ts";
import { liftHistory } from "./exposures.ts";
import { liftFigures, SPARKLINE_WEEKS } from "./liftSummary.ts";
import type { LiftFigures } from "./liftSummary.ts";
import { periodVolume } from "./periodVolume.ts";
import type { VolumeBy, VolumeRow } from "./periodVolume.ts";
import { blockEnd } from "./periods.ts";
import type { BlockInput, CompareSpan, Span } from "./periods.ts";
import type { PrHit } from "./prs.ts";
import type { MetricInput } from "./readiness.ts";
import { periodRecovery } from "./recovery.ts";
import type { Recovery } from "./recovery.ts";
import { summaryCaveats } from "./summaryCaveats.ts";
import type { SessionInput } from "./types.ts";
import type { Catalog } from "./volume.ts";
import { addDays, weekStart } from "./weeks.ts";

export interface SummaryInput {
  /** The lifter's local date now. */
  readonly today: string;
  readonly period: Span;
  readonly compare: CompareSpan | null;
  /** Every session up to today: PRs are judged against all of them. */
  readonly sessions: readonly SessionInput[];
  readonly catalog: Catalog;
  readonly planned: readonly PlannedSessionInput[];
  /** The block the period belongs to; adds weeks[] and lifts[].block with series. */
  readonly block: BlockInput | null;
  /** null without health:read. */
  readonly metrics: readonly MetricInput[] | null;
  readonly volume_by: VolumeBy;
  readonly series: boolean;
}

export interface TrainingSummary {
  readonly period: Span;
  readonly compare: CompareSpan | null;
  readonly adherence: Adherence;
  readonly sessions: number;
  readonly tonnage_lb: number;
  /** Lifts trained in the period, most notable first: PRs, then flags, then hard sets. */
  readonly lifts: readonly LiftFigures[];
  readonly volume: readonly VolumeRow[];
  readonly prs: readonly (PrHit & { readonly exercise_id: string })[];
  readonly recovery: Recovery | null;
  /** Block periods with series only. */
  readonly weeks?: readonly BlockWeek[];
  readonly caveats: readonly string[];
}

function notability(lift: LiftFigures): number {
  return (lift.prs.length > 0 ? 2 : 0) + (lift.flags.stall || lift.flags.rpe_drift ? 1 : 0);
}

function byNotability(a: LiftFigures, b: LiftFigures): number {
  return (
    notability(b) - notability(a) ||
    b.hard_sets - a.hard_sets ||
    Number(a.exercise_id > b.exercise_id) - Number(a.exercise_id < b.exercise_id)
  );
}

/** The period is the whole block (a block review), not one of its weeks. */
function isBlockPeriod(input: SummaryInput): input is SummaryInput & { readonly block: BlockInput } {
  const { block, period } = input;
  return block !== null && period.from === block.start && period.to === blockEnd(block);
}

/** A block's series starts at its first week; any other period shows the last 6 weeks. */
function seriesFrom(input: SummaryInput): string | null {
  if (!input.series) {
    return null;
  }
  if (isBlockPeriod(input)) {
    return input.period.from;
  }
  return addDays(weekStart(input.period.to), -7 * (SPARKLINE_WEEKS - 1));
}

export function trainingSummary(input: SummaryInput): TrainingSummary {
  const { period, compare, sessions, catalog, today } = input;
  const asOf = period.to < today ? period.to : today;
  const history = liftHistory(sessions, catalog);
  const blockPeriod = isBlockPeriod(input);
  const lifts: LiftFigures[] = [];
  for (const exposures of history.values()) {
    const figures = liftFigures({
      history: exposures,
      period,
      compare,
      as_of: asOf,
      today,
      series_from: seriesFrom(input),
      block: blockPeriod ? input.block : null,
    });
    if (figures !== null) {
      lifts.push(figures);
    }
  }
  lifts.sort(byNotability);
  const volume = periodVolume({ sessions, catalog, period, compare, by: input.volume_by });
  const recovery = input.metrics === null ? null : periodRecovery(input.metrics, period, asOf);
  const inPeriod = sessions.filter(
    (s) => (s.status ?? "completed") === "completed" && s.local_date >= period.from && s.local_date <= period.to,
  );
  const summary: TrainingSummary = {
    period,
    compare,
    adherence: adherence({
      planned: input.planned,
      sessions,
      from: period.from,
      to: period.to,
      as_of: today,
      week_from: input.block?.start ?? null,
    }),
    sessions: inPeriod.length,
    tonnage_lb: volume.tonnage_lb,
    lifts,
    volume: volume.rows,
    prs: lifts.flatMap((lift) => lift.prs.map((pr) => ({ ...pr, exercise_id: lift.exercise_id }))),
    recovery,
    caveats: summaryCaveats({ input, history, volume, recovery }),
  };
  if (!input.series || !blockPeriod) {
    return summary;
  }
  return { ...summary, weeks: blockWeeks({ block: input.block, planned: input.planned, sessions, as_of: today }) };
}
