// Turns the MCP Period names into local date spans, so models never do date
// math. A block is a program run, and its weeks start on its first day, so a
// program started on a Sunday runs Sunday to Saturday. Outside a block, weeks
// are calendar weeks, Monday to Sunday.
import { formatDay } from "./display.ts";
import { addDays, daysBetween, weekStart, weekStartFrom } from "./weeks.ts";

export interface Span {
  readonly label: string;
  readonly from: string;
  readonly to: string;
}

/** A program run: its first day (any weekday), its length in weeks and its deload weeks. */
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
  return addDays(block.start, 7 * block.weeks - 1);
}

/** Week 1, 2 … of the block a date falls in, or null outside it. */
export function blockWeek(block: BlockInput | null, localDate: string): number | null {
  if (block === null) {
    return null;
  }
  const days = daysBetween(block.start, localDate);
  const week = Math.floor(days / 7) + 1;
  return days < 0 || week > block.weeks ? null : week;
}

/** The first day of a date's week: the program week's inside the block, else the calendar week's Monday. */
export function weekOf(block: BlockInput | null, localDate: string): string {
  return blockWeek(block, localDate) === null || block === null
    ? weekStart(localDate)
    : weekStartFrom(localDate, block.start);
}

/** "Week 2" inside a block, else the fallback ("Last week"). */
function weekLabel(first: string, block: BlockInput | null, fallback: string): string {
  const week = blockWeek(block, first);
  return week === null ? fallback : `Week ${week}`;
}

function blockSpan(block: BlockInput | null, label: string): Span | null {
  return block === null ? null : { label, from: block.start, to: blockEnd(block) };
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
  const first = weekOf(block, today);
  if (typeof period !== "string") {
    return { label: `${formatDay(period.from)} – ${formatDay(period.to)}`, ...period };
  }
  switch (period) {
    case "this_week": {
      return { label: weekLabel(first, block, "This week"), from: first, to: addDays(first, 6) };
    }
    case "last_week": {
      const from = addDays(first, -7);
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

/** A whole week: a program week inside the block, else a calendar week. */
function isWeek(span: Span, block: BlockInput | null): boolean {
  return weekOf(block, span.from) === span.from && daysBetween(span.from, span.to) === 6;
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
    const from = block.start;
    return { label: "Week 1", from, to: addDays(from, 6), vs: "block start" };
  }
  const length = daysBetween(span.from, span.to) + 1;
  const from = addDays(span.from, -length);
  const to = addDays(span.from, -1);
  if (isWeek(span, block)) {
    return { label: weekLabel(from, block, "Prior week"), from, to, vs: "prior week" };
  }
  const label = length === 7 || length === 28 ? `Prior ${length} days` : `${formatDay(from)} – ${formatDay(to)}`;
  return { label, from, to, vs: "prior period" };
}
