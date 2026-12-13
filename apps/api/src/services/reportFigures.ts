// A report's figures in the shape the report app draws (its src/figures.ts):
// Topset's numbers for the period, worked out here and frozen on the report.
// The AI picks which lifts appear and in what order; it never sends a number.
import { ReportFigures } from "@topset/report-app/figures.ts";
import type { Lift, ProposalCard, Recovery, Week } from "@topset/report-app/figures.ts";
import type { LiftFigures } from "@topset/training/liftSummary.ts";
import { SPARKLINE_WEEKS } from "@topset/training/liftSummary.ts";
import { blockWeek } from "@topset/training/periods.ts";
import type { BlockInput } from "@topset/training/periods.ts";
import type { TrainingSummary } from "@topset/training/summary.ts";
import { addDays, weekStart } from "@topset/training/weeks.ts";
import { reportTiles, reportVolume } from "./reportTiles.ts";
import { exerciseRef } from "./summaryShape.ts";
import type { LoadedSummary } from "./trainingSummary.ts";
import { displayUnit } from "@topset/training/units.ts";

type Kind = "weekly" | "block";

/** The Mondays a lift's sparkline spans: the last 6 weeks, or every week of the block. */
function seriesWeeks(period: { readonly from: string; readonly to: string }, kind: Kind): string[] {
  const last = weekStart(period.to);
  const first = kind === "block" ? weekStart(period.from) : addDays(last, -7 * (SPARKLINE_WEEKS - 1));
  const weeks: string[] = [];
  for (let monday = first; monday <= last; monday = addDays(monday, 7)) {
    weeks.push(monday);
  }
  return weeks;
}

function flagOf(lift: LiftFigures): Lift["flag"] {
  if (lift.prs.length > 0) {
    return "pr";
  }
  return lift.flags.stall ? "stall" : null;
}

/** The last week against the one before it, from the filled series. */
function lastWeekChange(byWeek: Lift["e1rm_by_week"]): number | null {
  const last = byWeek.at(-1)?.e1rm_lb ?? null;
  const before = byWeek.at(-2)?.e1rm_lb ?? null;
  return last === null || before === null ? null : last - before;
}

function blockOf(lift: LiftFigures, block: BlockInput | null): Lift["block"] {
  if (lift.block === undefined || block === null) {
    return null;
  }
  const lastWeek = lift.e1rm_by_week?.at(-1)?.week_of;
  const toWeek = (lastWeek === undefined ? null : blockWeek(block, lastWeek)) ?? block.weeks;
  const { start_lb, end_lb, change_lb, from_week } = lift.block;
  return { start_lb, end_lb, change_lb, from_week, to_week: toWeek };
}

/** One picked lift. A lift without a loaded set in the period (a plank, a carry) draws without numbers. */
function liftOf(
  id: string,
  found: LiftFigures | undefined,
  scope: { kind: Kind; weeks: readonly string[]; block: BlockInput | null },
): Lift {
  const exercise = exerciseRef(id);
  if (found === undefined) {
    const empty = scope.weeks.map((week) => ({ week_of: week, e1rm_lb: null }));
    return {
      exercise,
      flag: null,
      top_set: null,
      e1rm_lb: null,
      change_lb: null,
      e1rm_by_week: empty,
      exposures: 0,
      block: null,
    };
  }
  const best = new Map((found.e1rm_by_week ?? []).map((week) => [week.week_of, week.e1rm_lb]));
  const byWeek = scope.weeks.map((week) => ({ week_of: week, e1rm_lb: best.get(week) ?? null }));
  return {
    exercise,
    flag: flagOf(found),
    top_set: found.top_set.display,
    e1rm_lb: found.e1rm?.value_lb ?? null,
    change_lb: scope.kind === "weekly" ? (found.e1rm?.change_lb ?? null) : lastWeekChange(byWeek),
    e1rm_by_week: byWeek,
    exposures: found.exposures ?? 0,
    block: scope.kind === "block" ? blockOf(found, scope.block) : null,
  };
}

function recoveryOf(summary: TrainingSummary): Recovery | null {
  if (summary.recovery === null) {
    return null;
  }
  return {
    days: summary.recovery.days.map((day) => ({ date: day.date, band: day.band === "none" ? null : day.band })),
  };
}

function weeksOf(summary: TrainingSummary): Week[] | null {
  return (
    summary.weeks?.map((week) => ({
      week: week.week,
      sessions_done: week.sessions_done,
      sessions_planned: week.sessions_planned,
      sets_done: week.sets_done,
      sets_planned: week.sets_planned,
      deload: week.deload,
      missed: [...week.missed],
    })) ?? null
  );
}

export interface FiguresRequest {
  readonly kind: Kind;
  /** The lifts the AI picked, in its order. */
  readonly liftIds: readonly string[];
  /** The AI that wrote the words. */
  readonly author: string;
  readonly proposal: ProposalCard | null;
  /** Said in the footer when recovery is hidden for want of health:read. */
  readonly recoveryHidden: string | null;
}

/** The figures save_report freezes and the report app draws, checked against the app's own schema. */
export function reportFigures(loaded: LoadedSummary, request: FiguresRequest): ReportFigures {
  const { summary, active, block } = loaded;
  const weeks = seriesWeeks(summary.period, request.kind);
  const byId = new Map(summary.lifts.map((lift) => [lift.exercise_id, lift]));
  const scope = { kind: request.kind, weeks, block };
  const lifts = request.liftIds.map((id) => liftOf(id, byId.get(id), scope));
  const recovery = recoveryOf(summary);
  return ReportFigures.parse({
    units: displayUnit(),
    program: active?.program.name ?? "No active program",
    author: request.author,
    tiles: reportTiles(loaded, { kind: request.kind, lifts }),
    lifts,
    volume: reportVolume(summary, request.kind),
    recovery,
    weeks: request.kind === "block" ? weeksOf(summary) : null,
    proposal: request.proposal,
    caveats: [
      ...summary.caveats,
      ...(recovery === null && request.recoveryHidden !== null ? [request.recoveryHidden] : []),
    ],
  });
}
