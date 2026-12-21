// One lift's figures for a period: its top set, e1RM against the comparison,
// PRs and flags, and with series the weekly e1RM a sparkline draws.
import { formatDelta, formatLb, formatSet } from "./display.ts";
import { within } from "./exposures.ts";
import type { Exposure, WorkSet } from "./exposures.ts";
import { liftFlags } from "./flags.ts";
import { blockWeek } from "./periods.ts";
import type { BlockInput, CompareSpan } from "./periods.ts";
import { periodPrs } from "./prs.ts";
import type { PrHit, PrKind } from "./prs.ts";
import { addDays, daysBetween } from "./weeks.ts";

/** A report's sparkline shows this many weeks, the reported week last. */
export const SPARKLINE_WEEKS = 6;

export interface TopSetLine extends WorkSet {
  readonly display: string;
  readonly date: string;
  readonly days_ago: number;
}

export interface E1rmChange {
  readonly value_lb: number;
  readonly change_lb: number | null;
  readonly vs: CompareSpan["vs"] | null;
  /** "Est. max 382 (+6)", "Est. max 88 (=)", or "Est. max 382" with nothing to compare. */
  readonly display: string;
}

export interface E1rmWeek {
  readonly week_of: string;
  readonly e1rm_lb: number;
  /** The set the week's best came from: "185 × 8 @ 8". */
  readonly best_set: string;
}

export interface BlockChange {
  readonly start_lb: number;
  readonly end_lb: number;
  readonly change_lb: number;
  /** The block week the lift first appears, so a lift added later says "from week 4". */
  readonly from_week: number;
  readonly display: string;
}

export interface LiftFigures {
  readonly exercise_id: string;
  readonly top_set: TopSetLine;
  readonly e1rm: E1rmChange | null;
  readonly flags: { readonly pr: readonly PrKind[]; readonly stall: boolean; readonly rpe_drift: boolean };
  readonly prs: readonly PrHit[];
  /** Hard sets in the period, which ranks lifts. */
  readonly hard_sets: number;
  /** series only: weeks with an e1RM, oldest first. */
  readonly e1rm_by_week?: readonly E1rmWeek[];
  /** series only: sessions in the series window. Under 3 draws dots, not a line. */
  readonly exposures?: number;
  /** Block periods only. */
  readonly block?: BlockChange;
}

function bestE1rmIn(exposures: readonly Exposure[]): number | null {
  let best: number | null = null;
  for (const e of exposures) {
    if (e.e1rm_lb !== null && (best === null || e.e1rm_lb > best)) {
      best = e.e1rm_lb;
    }
  }
  return best;
}

function topSetIn(exposures: readonly Exposure[], today: string): TopSetLine | null {
  let top: { set: WorkSet; date: string } | null = null;
  for (const e of exposures) {
    const set = e.top_set;
    if (set === null) {
      continue;
    }
    if (top === null || set.load_lb > top.set.load_lb || (set.load_lb === top.set.load_lb && set.reps > top.set.reps)) {
      top = { set, date: e.local_date };
    }
  }
  if (top === null) {
    return null;
  }
  return {
    ...top.set,
    display: formatSet(top.set),
    date: top.date,
    days_ago: Math.max(0, daysBetween(top.date, today)),
  };
}

function e1rmChange(value: number | null, prior: number | null, compare: CompareSpan | null): E1rmChange | null {
  if (value === null) {
    return null;
  }
  if (compare === null || prior === null) {
    return { value_lb: value, change_lb: null, vs: compare?.vs ?? null, display: `Est. max ${formatLb(value, true)}` };
  }
  const change = value - prior;
  return {
    value_lb: value,
    change_lb: change,
    vs: compare.vs,
    display: `Est. max ${formatLb(value, true)} (${formatDelta(change, true)})`,
  };
}

/** Best e1RM per calendar week, oldest first; weeks without one are left out. */
export function e1rmByWeek(exposures: readonly Exposure[]): E1rmWeek[] {
  const weeks = new Map<string, E1rmWeek>();
  for (const e of exposures) {
    if (e.e1rm_lb === null || e.e1rm_set === null) {
      continue;
    }
    const best = weeks.get(e.week_of);
    if (best === undefined || e.e1rm_lb > best.e1rm_lb) {
      weeks.set(e.week_of, { week_of: e.week_of, e1rm_lb: e.e1rm_lb, best_set: formatSet(e.e1rm_set) });
    }
  }
  return [...weeks.values()];
}

/**
 * A calendar week's Monday, or the block's first day when the block starts
 * later that week, so a Sunday start's first workout counts as week 1.
 */
function calendarWeekInBlock(monday: string, block: BlockInput): string {
  return monday < block.start && addDays(monday, 6) >= block.start ? block.start : monday;
}

/**
 * e1RM from the first block week the lift has one to the last. Deload weeks
 * are left out, so a block that ends on a deload isn't read as a loss.
 */
export function blockChange(weeks: readonly E1rmWeek[], block: BlockInput): BlockChange | null {
  const weekNumber = (w: E1rmWeek): number | null => blockWeek(block, calendarWeekInBlock(w.week_of, block));
  const isDeload = (w: E1rmWeek): boolean => block.deload_weeks.includes(weekNumber(w) ?? 0);
  const working = weeks.some((w) => !isDeload(w)) ? weeks.filter((w) => !isDeload(w)) : weeks;
  const first = working[0];
  const last = working.at(-1);
  const fromWeek = first === undefined ? null : weekNumber(first);
  if (first === undefined || last === undefined || fromWeek === null) {
    return null;
  }
  const change = last.e1rm_lb - first.e1rm_lb;
  const display = `Est. max ${formatLb(first.e1rm_lb, true)} \u2192 ${formatLb(last.e1rm_lb, true)} (${formatDelta(change, true)})`;
  return { start_lb: first.e1rm_lb, end_lb: last.e1rm_lb, change_lb: change, from_week: fromWeek, display };
}

export interface LiftInput {
  /** The lift's whole history, oldest first. */
  readonly history: readonly Exposure[];
  readonly period: { readonly from: string; readonly to: string };
  readonly compare: CompareSpan | null;
  /** Flags and days_ago are judged on this date: today, or the period's end if earlier. */
  readonly as_of: string;
  readonly today: string;
  /** With series, where the weekly e1RM starts. null without series. */
  readonly series_from: string | null;
  /** For block periods: adds the start-to-end change. */
  readonly block: BlockInput | null;
}

/** null when the lift has no load-based work set in the period (timed holds, cardio). */
export function liftFigures(input: LiftInput): LiftFigures | null {
  const { history, period, compare, as_of, series_from, block } = input;
  const inPeriod = within(history, period.from, period.to);
  const topSet = topSetIn(inPeriod, input.today);
  const id = history[0]?.exercise_id;
  if (topSet === null || id === undefined) {
    return null;
  }
  const prior = compare === null ? null : bestE1rmIn(within(history, compare.from, compare.to));
  const prs = periodPrs(inPeriod);
  const figures: LiftFigures = {
    exercise_id: id,
    top_set: topSet,
    e1rm: e1rmChange(bestE1rmIn(inPeriod), prior, compare),
    flags: { pr: prs.map((pr) => pr.kind), ...liftFlags(history, as_of) },
    prs,
    hard_sets: inPeriod.reduce((sum, e) => sum + e.hard_sets, 0),
  };
  if (series_from === null) {
    return figures;
  }
  const seriesExposures = within(history, series_from, period.to);
  const weeks = e1rmByWeek(seriesExposures);
  const change = block === null ? null : blockChange(weeks, block);
  return {
    ...figures,
    e1rm_by_week: weeks,
    exposures: seriesExposures.length,
    ...(change === null ? {} : { block: change }),
  };
}
