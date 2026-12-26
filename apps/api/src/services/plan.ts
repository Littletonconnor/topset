// What a program planned in a span of dates.
// Planned sessions come from each day's weekday within the program's weeks,
// which run 7 days from its first day; a day with no weekday is planned on
// each week's first day. A program on any days plans every day on its week's
// last day, so a day only counts as missed once its week is over, and the next
// day is simply the first one not done yet. Deload weeks plan fewer sets, and an
// easy week after a long break at most two of each lift.
// A rest day (skip_day) drops that week's session; a moved day (move_day)
// plans it on its new date.
import type { ProgramVersion, Schedule } from "@topset/schema/program.ts";
import type { PlannedSessionInput } from "@topset/training/adherence.ts";
import { EASY_SETS, blockRuns, isEasyDay, weekFirstDay } from "@topset/training/blockRuns.ts";
import { addDays } from "@topset/training/weeks.ts";
import { blockWeek, blockWeekStart } from "@topset/training/periods.ts";
import type { BlockInput } from "@topset/training/periods.ts";
import { opsFor } from "./dayAdjustments.ts";
import type { DayAdjustment } from "./dayAdjustments.ts";
import { writtenDay } from "./programWeeks.ts";

const WEEKDAYS = ["mon", "tue", "wed", "thu", "fri", "sat", "sun"] as const;

export interface PlannedDay {
  readonly date: string;
  readonly dayKey: string;
  readonly name: string;
  readonly week: number;
  readonly sets: number;
}

export interface PlanScope {
  readonly version: Pick<ProgramVersion, "days" | "weeks" | "deload"> & { readonly schedule?: Schedule };
  readonly block: BlockInput;
  /** The program's dated changes; left out, every session falls on its planned day. */
  readonly adjustments?: readonly DayAdjustment[];
}

function setsFor(
  day: ProgramVersion["days"][number],
  week: { number: number; easy: boolean; deloadDelta: number },
): number {
  return writtenDay(day, week.number).prescriptions.reduce(
    (total, slot) => total + (week.easy ? Math.min(EASY_SETS, slot.sets) : Math.max(1, slot.sets + week.deloadDelta)),
    0,
  );
}

/** Each session as the program plans it, before dated changes. */
function scheduled(scope: PlanScope, span: { from: string; to: string }): PlannedDay[] {
  const { version, block } = scope;
  const planned: PlannedDay[] = [];
  const runs = blockRuns(block.start, block.resumes);
  for (let date = span.from; date <= span.to; date = addDays(date, 1)) {
    const week = blockWeek(block, date);
    if (week === null) {
      continue;
    }
    const weekday = WEEKDAYS[(new Date(`${date}T00:00:00Z`).getUTCDay() + 6) % 7];
    const deloadDelta = version.deload?.weeks.includes(week) === true ? version.deload.sets_delta : 0;
    const easy = isEasyDay(runs, date);
    const weekStart = blockWeekStart(block, date);
    const anyDays = version.schedule === "any_days";
    for (const day of version.days) {
      const dated = anyDays
        ? date === addDays(weekStart, 6)
        : day.weekday === weekday || (day.weekday === null && date === weekStart);
      if (dated) {
        planned.push({
          date,
          dayKey: day.day_key,
          name: day.name,
          week,
          sets: setsFor(day, { number: week, easy, deloadDelta }),
        });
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
  const { block } = scope;
  const wide = { from: blockWeekStart(block, span.from), to: addDays(blockWeekStart(block, span.to), 6) };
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
  const from = weekFirstDay(blockRuns(scope.block.start, scope.block.resumes), week);
  const found = scheduled(scope, { from, to: addDays(from, 6) }).find((day) => day.dayKey === dayKey);
  return found?.date ?? null;
}

type Logged = readonly { readonly local_date: string; readonly day_key: string | null }[];

/**
 * On any days: the first day of this program week, in program order, that
 * isn't done yet, due today; once every day is done, next week's first day,
 * due when that week starts.
 */
function nextInOrder(scope: PlanScope, sessions: Logged, today: string): PlannedDay | null {
  const start = scope.block.start;
  const first = today < start ? start : blockWeekStart(scope.block, today);
  for (const weekStart of [first, addDays(first, 7)]) {
    const weekEnd = addDays(weekStart, 6);
    const done = new Set(
      sessions.filter((s) => s.local_date >= weekStart && s.local_date <= weekEnd).map((s) => s.day_key),
    );
    const next = plannedDays(scope, { from: weekStart, to: weekEnd }).find((day) => !done.has(day.dayKey));
    if (next !== undefined) {
      return { ...next, date: weekStart > today ? weekStart : today };
    }
  }
  return null;
}

/**
 * The next planned session from `today` on, within two weeks, that isn't done.
 * A day counts as done once a session of it is logged anywhere in its program
 * week, early or late, the way adherence pairs them.
 */
export function nextUndone(scope: PlanScope, sessions: Logged, today: string): PlannedDay | null {
  if (scope.version.schedule === "any_days") {
    return nextInOrder(scope, sessions, today);
  }
  const inWeek = (date: string, dayKey: string | null): string =>
    `${blockWeekStart(scope.block, date)}/${dayKey ?? ""}`;
  const done = new Set(sessions.map((session) => inWeek(session.local_date, session.day_key)));
  const next = plannedDays(scope, { from: today, to: addDays(today, 13) }).find(
    (day) => !done.has(inWeek(day.date, day.dayKey)),
  );
  return next ?? null;
}
