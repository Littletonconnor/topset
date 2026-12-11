// Turns the MCP Period names into local date spans, so models never do date
// math. Weeks are calendar weeks, Monday to Sunday. A block is a program run.
import { formatDay } from "./display.ts";
import { addDays, daysBetween, weekStart } from "./weeks.ts";

export interface Span {
  readonly label: string;
  readonly from: string;
  readonly to: string;
}

/** A program run: its first Monday, its length in weeks and its deload weeks. */
export interface BlockInput {
  readonly start: string;
  readonly weeks: number;
  readonly deload_weeks: readonly number[];
}

export type PeriodName = "this_week" | "last_week" | "last_7_days" | "last_28_days" | "this_block" | "last_block";
export type PeriodInput = PeriodName | { readonly from: string; readonly to: string };
export type CompareTo = "prior_period" | "plan" | "block_start" | "none";
export type CompareVs = "prior week" | "prior period" | "block start";

export interface CompareSpan extends Span {
  /** What an e1RM change is measured against, as E1rmChange.vs says it. */
  readonly vs: CompareVs;
}

export function blockEnd(block: BlockInput): string {
  return addDays(weekStart(block.start), 7 * block.weeks - 1);
}

/** Week 1, 2 … of the block a date falls in, or null outside it. */
export function blockWeek(block: BlockInput | null, localDate: string): number | null {
  if (block === null) {
    return null;
  }
  const days = daysBetween(weekStart(block.start), localDate);
  const week = Math.floor(days / 7) + 1;
  return days < 0 || week > block.weeks ? null : week;
}

/** "Week 2" inside a block, else the fallback ("Last week"). */
function weekLabel(monday: string, block: BlockInput | null, fallback: string): string {
  const week = blockWeek(block, monday);
  return week === null ? fallback : `Week ${week}`;
}

function blockSpan(block: BlockInput | null, label: string): Span | null {
  return block === null ? null : { label, from: weekStart(block.start), to: blockEnd(block) };
}

export interface ResolveInput {
  readonly period: PeriodInput;
  /** The lifter's local date today. */
  readonly today: string;
  /** The active program's run, for this_block and week labels. */
  readonly block: BlockInput | null;
  /** The run that ended most recently, for last_block. */
  readonly previous_block: BlockInput | null;
}

/** The span a Period means today. null when it names a block that doesn't exist. */
export function resolvePeriod({ period, today, block, previous_block }: ResolveInput): Span | null {
  const monday = weekStart(today);
  if (typeof period !== "string") {
    return { label: `${formatDay(period.from)} – ${formatDay(period.to)}`, ...period };
  }
  switch (period) {
    case "this_week": {
      return { label: weekLabel(monday, block, "This week"), from: monday, to: addDays(monday, 6) };
    }
    case "last_week": {
      const from = addDays(monday, -7);
      return { label: weekLabel(from, block, "Last week"), from, to: addDays(from, 6) };
    }
    case "last_7_days": {
      return { label: "Last 7 days", from: addDays(today, -6), to: today };
    }
    case "last_28_days": {
      return { label: "Last 28 days", from: addDays(today, -27), to: today };
    }
    case "this_block": {
      return blockSpan(block, "This block");
    }
    case "last_block": {
      return blockSpan(previous_block, "Last block");
    }
  }
}

function isCalendarWeek(span: Span): boolean {
  return weekStart(span.from) === span.from && daysBetween(span.from, span.to) === 6;
}

/** The span a period is compared with. null for "none" and "plan" (adherence is the plan comparison). */
export function compareSpan(span: Span, compareTo: CompareTo, block: BlockInput | null): CompareSpan | null {
  if (compareTo === "none" || compareTo === "plan") {
    return null;
  }
  if (compareTo === "block_start") {
    if (block === null) {
      return null;
    }
    const from = weekStart(block.start);
    return { label: "Week 1", from, to: addDays(from, 6), vs: "block start" };
  }
  const length = daysBetween(span.from, span.to) + 1;
  const from = addDays(span.from, -length);
  const to = addDays(span.from, -1);
  if (isCalendarWeek(span)) {
    return { label: weekLabel(from, block, "Prior week"), from, to, vs: "prior week" };
  }
  const label = length === 7 || length === 28 ? `Prior ${length} days` : `${formatDay(from)} – ${formatDay(to)}`;
  return { label, from, to, vs: "prior period" };
}
