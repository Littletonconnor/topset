// get_program's `adjusted`: each dated change from this week on, in words the
// lifter would use, with where the session runs and why.
import type { AdjustOp } from "@topset/schema/changes.ts";
import type { GetProgramOutput } from "@topset/schema/mcp/readPlan.ts";
import type { ProgramDay } from "@topset/schema/program.ts";
import type { z } from "zod";
import { DAY_NAMES, weekdayOf } from "./adjustmentChecks.ts";
import type { DayAdjustment } from "./dayAdjustments.ts";
import { loadText, shortDate } from "./display.ts";
import { opsFor } from "./dayAdjustments.ts";
import { plannedOn } from "./plan.ts";
import type { PlanScope } from "./plan.ts";

type Adjusted = z.input<typeof GetProgramOutput>["adjusted"][number];

/** "Thu 17 Dec". */
export const dayDate = (date: string): string => `${DAY_NAMES[weekdayOf(date)]} ${shortDate(date)}`;

function sets(delta: number): string {
  const count = Math.abs(delta);
  return `${count} ${count === 1 ? "set" : "sets"} ${delta > 0 ? "more" : "fewer"}`;
}

/** One op in words: "Back Squat: load −10%", "Rest day". */
function describe(op: AdjustOp, names: ReadonlyMap<string, string>, slots: ReadonlyMap<string, string>): string {
  const slotName = (key: string | undefined) => {
    const id = key === undefined ? undefined : slots.get(key);
    return id === undefined ? "Every exercise" : (names.get(id) ?? id);
  };
  switch (op.op) {
    case "scale_load": {
      return `${slotName(op.slot_key)}: load ${op.pct > 0 ? "+" : "−"}${Math.abs(op.pct)}%`;
    }
    case "change_sets": {
      return `${slotName(op.slot_key)}: ${sets(op.delta)}`;
    }
    case "set_load": {
      return `${slotName(op.slot_key)}: ${loadText(op.load_lb)}`;
    }
    case "swap_exercise": {
      return `${slotName(op.slot_key)} → ${names.get(op.exercise_id) ?? op.exercise_id}`;
    }
    case "skip_exercise": {
      return `Skipped ${slotName(op.slot_key)}`;
    }
    case "skip_day": {
      return "Rest day";
    }
    case "move_day": {
      return `Moved to ${dayDate(op.to)}`;
    }
    case "add_from_day": {
      return `Added ${slotName(op.slot_key)}: ${op.sets} ${op.sets === 1 ? "set" : "sets"}`;
    }
  }
}

/** Every op of one week's day in words, joined, for an AI to read. The phone names the weights each lift opens at instead. */
function adjustmentLine(
  ops: readonly AdjustOp[],
  days: readonly ProgramDay[],
  names: ReadonlyMap<string, string>,
): string {
  // Every day's slots, because a lift can join from another day.
  const slots = new Map(days.flatMap((day) => day.prescriptions.map((slot) => [slot.slot_key, slot.exercise_id])));
  return ops.map((op) => describe(op, names, slots)).join("; ");
}

/** Where one week's day runs after its changes: its new date, or null on a rest day. */
export function runsOn(ops: readonly AdjustOp[], plannedDate: string): string | null {
  if (ops.some((op) => op.op === "skip_day")) {
    return null;
  }
  return ops.findLast((op) => op.op === "move_day")?.to ?? plannedDate;
}

/** One entry per adjusted day and week, from `fromWeek` on, in week then day order. */
export function adjustedDays(
  scope: PlanScope & { readonly adjustments: readonly DayAdjustment[] },
  fromWeek: number,
  names: ReadonlyMap<string, string>,
): Adjusted[] {
  const seen = new Set<string>();
  const out: Adjusted[] = [];
  for (const adjustment of scope.adjustments) {
    const key = `${adjustment.week}/${adjustment.dayKey}`;
    const day = scope.version.days.find((d) => d.day_key === adjustment.dayKey);
    const planned = plannedOn(scope, adjustment.week, adjustment.dayKey);
    if (adjustment.week < fromWeek || seen.has(key) || day === undefined || planned === null) {
      continue;
    }
    seen.add(key);
    const mine = scope.adjustments.filter((a) => a.week === adjustment.week && a.dayKey === adjustment.dayKey);
    const ops = opsFor(mine, adjustment.week, adjustment.dayKey);
    out.push({
      week: adjustment.week,
      day_key: day.day_key,
      name: day.name,
      planned_on: planned,
      runs_on: runsOn(ops, planned),
      display: adjustmentLine(ops, scope.version.days, names),
      reason: mine.findLast((a) => a.reason !== null)?.reason ?? null,
      by: mine.at(-1)?.by ?? adjustment.by,
    });
  }
  return out.toSorted((a, b) => a.planned_on.localeCompare(b.planned_on));
}
