// get_training_summary: a period at a glance, the figures a weekly check-in
// or block review quotes. The math is packages/training's trainingSummary;
// this loads its inputs in one query per table and shapes the result.
import type { GetTrainingSummaryInput, GetTrainingSummaryOutput } from "@topset/schema/mcp/readSummary.ts";
import { formatDay } from "@topset/training/display.ts";
import { blockWeek, compareSpan } from "@topset/training/periods.ts";
import type { BlockInput, Span } from "@topset/training/periods.ts";
import type { BlockWeek } from "@topset/training/block.ts";
import { trainingSummary } from "@topset/training/summary.ts";
import type { TrainingSummary } from "@topset/training/summary.ts";
import type { SessionInput } from "@topset/training/types.ts";
import type { z } from "zod";
import { hasScope } from "./caller.ts";
import type { Caller, Deps } from "./caller.ts";
import { trainingCatalog } from "./catalog.ts";
import { isFailure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { loadSessions } from "./history.ts";
import { periodScope } from "./pastPrograms.ts";
import { plannedDays, plannedInputs } from "./plan.ts";
import { loadDayAdjustments } from "./dayAdjustments.ts";
import { deloadDue } from "./deloadDue.ts";
import type { DayAdjustment } from "./dayAdjustments.ts";
import { getActiveProgram } from "./programs.ts";
import type { ActiveProgram } from "./programs.ts";
import { loadMetrics } from "./readiness.ts";
import { envelope, readContext } from "./readContext.ts";
import type { ReadContext } from "./readContext.ts";
import {
  exerciseRef,
  liftLine,
  recoveryOf,
  SHOWN_LIFTS,
  shownLifts,
  summaryHeadline,
  volumeRows,
} from "./summaryShape.ts";

type Input = z.output<typeof GetTrainingSummaryInput>;
type Output = z.input<typeof GetTrainingSummaryOutput>;

/** A period that ends after today: its figures are partial, so a low week isn't read as a missed one. */
function inProgressCaveat(span: Span, today: string): string[] {
  if (span.to <= today) {
    return [];
  }
  return [
    `${span.label} runs to ${formatDay(span.to)}; figures count only what's logged so far, so hard sets read low until it ends.`,
  ];
}

const NO_HEALTH_SCOPE = "Recovery is left out: this connection wasn't granted health:read.";

/** The plan for the period, and for the whole block when series draws its weeks. */
function plannedFor(
  active: ActiveProgram | null,
  block: BlockInput | null,
  scope: { span: Span; series: boolean; adjustments: readonly DayAdjustment[] },
) {
  if (active === null || block === null) {
    return [];
  }
  const { span, series, adjustments } = scope;
  const from = series && block.start < span.from ? block.start : span.from;
  return plannedInputs(plannedDays({ version: active.version, block, adjustments }, { from, to: span.to }));
}

function programLine(active: ActiveProgram | null, block: BlockInput | null, date: string): Output["program"] {
  const week = blockWeek(block, date);
  if (active === null || block === null || week === null) {
    return null;
  }
  return { id: active.program.id, name: active.program.name, week, of: block.weeks };
}

/** Recovery is on by default with health:read; asking for it without the scope gets a caveat, not an error. */
function recoveryWanted(caller: Caller, input: Input): { load: boolean; caveat: string | null } {
  const granted = hasScope(caller, "health:read");
  const asked = input.include_recovery ?? granted;
  return { load: asked && granted, caveat: asked && !granted ? NO_HEALTH_SCOPE : null };
}

function weekLine(week: BlockWeek): NonNullable<Output["weeks"]>[number] {
  const { week: number, from, sessions_done, sessions_planned, sets_done, sets_planned, deload, missed } = week;
  return { week: number, from, sessions_done, sessions_planned, sets_done, sets_planned, deload, missed: [...missed] };
}

/** Everything one period's summary is built from, for get_training_summary and save_report. */
export interface LoadedSummary {
  readonly context: ReadContext;
  /** The program the period is about: the last one for last_block, else the active one. */
  readonly found: ActiveProgram | null;
  readonly block: BlockInput | null;
  readonly sessions: readonly SessionInput[];
  readonly summary: TrainingSummary;
  /** The summary's own caveats, plus the in-progress and health:read ones. */
  readonly caveats: readonly string[];
}

export async function loadTrainingSummary(deps: Deps, caller: Caller, input: Input): Promise<LoadedSummary | Failure> {
  const [context, active] = await Promise.all([readContext(deps, caller), getActiveProgram(deps, caller)]);
  const scope = await periodScope(deps, caller, { period: input.period, context, active });
  if (isFailure(scope)) {
    return scope;
  }
  const { found, block, span } = scope;
  const recovery = recoveryWanted(caller, input);
  const [sessions, metrics, adjustments] = await Promise.all([
    loadSessions(deps, caller, { exerciseIds: null, to: context.today }),
    recovery.load ? loadMetrics(deps, caller, span) : null,
    found === null ? [] : loadDayAdjustments(deps, caller, found.program.id),
  ]);
  const summary = trainingSummary({
    today: context.today,
    period: span,
    compare: compareSpan(span, input.compare_to, block),
    sessions,
    catalog: trainingCatalog(),
    planned: plannedFor(found, block, { span, series: input.series, adjustments }),
    block,
    metrics,
    volume_by: input.volume_by,
    series: input.series,
  });
  const caveats = [
    ...inProgressCaveat(span, context.today),
    ...summary.caveats,
    ...(recovery.caveat === null ? [] : [recovery.caveat]),
  ];
  return { context, found, block, sessions, summary, caveats };
}

/** A loaded summary in the get_training_summary contract. */
export function summaryOutput(loaded: LoadedSummary, input: Input): Output {
  const { context, found, block, summary, caveats } = loaded;
  const span = summary.period;
  const program = programLine(found, block, span.to < context.today ? span.to : context.today);
  const weeks = program === null ? null : { week: program.week, deloads: found?.version.deload?.weeks ?? [] };
  const deload = deloadDue(summary.lifts, weeks);
  return {
    ...envelope(context, { headline: summaryHeadline(summary, deload.due), caveats }),
    period: summary.period,
    compare:
      summary.compare === null
        ? null
        : { label: summary.compare.label, from: summary.compare.from, to: summary.compare.to },
    program,
    adherence: {
      sessions_done: summary.adherence.sessions_done,
      sessions_planned: summary.adherence.sessions_planned,
      sets_done: summary.adherence.sets_done,
      sets_planned: summary.adherence.sets_planned,
      pct: summary.adherence.pct,
      display: summary.adherence.display,
    },
    lifts: shownLifts(summary.lifts).map(liftLine),
    more_lifts: Math.max(0, summary.lifts.length - SHOWN_LIFTS),
    volume: volumeRows(summary.volume, input.volume_by),
    prs: summary.prs.map((pr) => ({ exercise: exerciseRef(pr.exercise_id), kind: pr.kind, display: pr.display })),
    recovery: recoveryOf(summary.recovery, input.series),
    deload,
    ...(summary.weeks === undefined ? {} : { weeks: summary.weeks.map(weekLine) }),
  };
}

export async function summarizeTraining(deps: Deps, caller: Caller, input: Input): Promise<Output | Failure> {
  const loaded = await loadTrainingSummary(deps, caller, input);
  return isFailure(loaded) ? loaded : summaryOutput(loaded, input);
}
