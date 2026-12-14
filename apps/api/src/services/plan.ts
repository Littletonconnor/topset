// What a program planned in a span of dates.
// Planned sessions come from each day's weekday within the program's weeks,
// which run 7 days from its first day; a day with no weekday is planned on
// each week's first day. Deload weeks plan fewer sets.
// A rest day (skip_day) drops that week's session; a moved day (move_day)
// plans it on its new date.
import type { ProgramVersion } from "@topset/schema/program.ts";
import type { PlannedSessionInput } from "@topset/training/adherence.ts";
import { addDays, weekStartFrom } from "@topset/training/weeks.ts";
import { blockWeek } from "@topset/training/periods.ts";
import type { BlockInput } from "@topset/training/periods.ts";
import { opsFor } from "./dayAdjustments.ts";
import type { DayAdjustment } from "./dayAdjustments.ts";

const WEEKDAYS = ["mon", "tue", "wed", "thu", "fri", "sat", "sun"] as const;

export interface PlannedDay {
  readonly date: string;
  readonly dayKey: string;
  readonly name: string;
  readonly week: number;
  readonly sets: number;
}

export interface PlanScope {
  readonly version: Pick<ProgramVersion, "days" | "weeks" | "deload">;
  readonly block: BlockInput;
  /** The program's dated changes; left out, every session falls on its planned day. */
  readonly adjustments?: readonly DayAdjustment[];
}

function setsFor(day: ProgramVersion["days"][number], deloadDelta: number): number {
  return day.prescriptions.reduce((total, slot) => total + Math.max(1, slot.sets + deloadDelta), 0);
}

/** Each session as the program plans it, before dated changes. */
function scheduled(scope: PlanScope, span: { from: string; to: string }): PlannedDay[] {
  const { version, block } = scope;
  const planned: PlannedDay[] = [];
  for (let date = span.from; date <= span.to; date = addDays(date, 1)) {
    const week = blockWeek(block, date);
    if (week === null) {
      continue;
    }
    const weekday = WEEKDAYS[(new Date(`${date}T00:00:00Z`).getUTCDay() + 6) % 7];
    const deloadDelta = version.deload?.weeks.includes(week) === true ? version.deload.sets_delta : 0;
    for (const day of version.days) {
      const dated = day.weekday === weekday || (day.weekday === null && date === weekStartFrom(date, block.start));
      if (dated) {
        planned.push({ date, dayKey: day.day_key, name: day.name, week, sets: setsFor(day, deloadDelta) });
      }
    }
  }
  return planned;
}

/** The date a session falls on after its week's changes, or null on a rest day. */
function datedOn(day: PlannedDay, adjustments: readonly DayAdjustment[]): string | null {
  let date: string | null = day.date;
  for (const op of opsFor(adjustments, day.week, day.dayKey)) {
    if (op.op === "skip_day") {
      date = null;
    } else if (op.op === "move_day" && date !== null) {
      date = op.to;
    }
  }
  return date;
}

/**
 * Each planned session from `from` to `to`, oldest first, with rest days left
 * out and moved days on their new date. Undated days fall on their week's first day.
 */
export function plannedDays(scope: PlanScope, span: { from: string; to: string }): PlannedDay[] {
  const adjustments = scope.adjustments ?? [];
  if (adjustments.length === 0) {
    return scheduled(scope, span);
  }
  // A moved session stays in its week, so the weeks around the span hold every session that can land in it.
  const first = scope.block.start;
  const wide = { from: weekStartFrom(span.from, first), to: addDays(weekStartFrom(span.to, first), 6) };
  return scheduled(scope, wide)
    .flatMap((day) => {
      const date = datedOn(day, adjustments);
      return date === null || date < span.from || date > span.to ? [] : [{ ...day, date }];
    })
    .toSorted((a, b) => a.date.localeCompare(b.date));
}

/** The plan in the shape packages/training's adherence reads. */
export function plannedInputs(days: readonly PlannedDay[]): PlannedSessionInput[] {
  return days.map((day) => ({ local_date: day.date, day_key: day.dayKey, name: day.name, sets_planned: day.sets }));
}

/** The date a program plans one week's day on, before dated changes. */
export function plannedOn(scope: PlanScope, week: number, dayKey: string): string | null {
  const from = addDays(scope.block.start, (week - 1) * 7);
  const found = scheduled(scope, { from, to: addDays(from, 6) }).find((day) => day.dayKey === dayKey);
  return found?.date ?? null;
}

/**
 * The next planned session from `today` on, within two weeks, that isn't done.
 * A day counts as done once a session of it is logged anywhere in its program
 * week, early or late, the way adherence pairs them.
 */
export function nextUndone(
  scope: PlanScope,
  sessions: readonly { readonly local_date: string; readonly day_key: string | null }[],
  today: string,
): PlannedDay | null {
  const start = scope.block.start;
  const inWeek = (date: string, dayKey: string | null): string => `${weekStartFrom(date, start)}/${dayKey ?? ""}`;
  const done = new Set(sessions.map((session) => inWeek(session.local_date, session.day_key)));
  const next = plannedDays(scope, { from: today, to: addDays(today, 13) }).find(
    (day) => !done.has(inWeek(day.date, day.dayKey)),
  );
  return next ?? null;
}
