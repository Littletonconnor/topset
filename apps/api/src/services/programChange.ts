// A ProgramChange applied to a version: the next version's content and the
// diff the review card draws. Used when an AI proposes the change, and again
// when the lifter accepts it.
import type { Diff } from "@topset/schema/audit.ts";
import type { ChangeOp } from "@topset/schema/changes.ts";
import type { ProgramVersion } from "@topset/schema/program.ts";
import { isFailure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { addExercise, removeExercise, reorder, swapExercise, updatePrescription } from "./programApply.ts";
import type { Context, Op, PlanState } from "./programApply.ts";
import { applyDayOp } from "./programApplyDays.ts";
import { scheduleProblem } from "./programSchedule.ts";
import { plural } from "./display.ts";

const SLOT_OPS = ["swap_exercise", "update_prescription", "add_exercise", "remove_exercise", "reorder"] as const;

export type SlotOp = Op<(typeof SLOT_OPS)[number]>;

const SLOT_OP_NAMES: ReadonlySet<ChangeOp["op"]> = new Set(SLOT_OPS);

/** Ops that edit exercises inside a day; the rest edit days, length or progression. */
export const isSlotOp = (op: ChangeOp): op is SlotOp => SLOT_OP_NAMES.has(op.op);

/** Applies one op that edits exercises inside a day. */
export function applySlotOp(op: SlotOp, context: Context): Failure | null {
  switch (op.op) {
    case "swap_exercise": {
      return swapExercise(op, context);
    }
    case "update_prescription": {
      return updatePrescription(op, context);
    }
    case "add_exercise": {
      return addExercise(op, context);
    }
    case "remove_exercise": {
      return removeExercise(op, context);
    }
    case "reorder": {
      return reorder(op, context);
    }
  }
}

const applyOp = (op: ChangeOp, context: Context): Failure | null =>
  isSlotOp(op) ? applySlotOp(op, context) : applyDayOp(op, context);

export function planOf(
  version: Pick<ProgramVersion, "days" | "weeks" | "deload" | "ramp" | "schedule" | "progression">,
): PlanState {
  return structuredClone({
    days: version.days,
    weeks: version.weeks,
    deload: version.deload,
    ramp: version.ramp,
    schedule: version.schedule,
    progression: version.progression,
  });
}

export interface AppliedChange {
  readonly plan: PlanState;
  readonly diff: Diff;
}

function unchangedLine(plan: PlanState, touched: number, thisWeekKept: boolean): string {
  const slots = plan.days.reduce((n, day) => n + day.prescriptions.length, 0);
  const others = Math.max(0, slots - touched);
  const parts = [`${plural(others, "other exercise")} unchanged`];
  if (thisWeekKept) {
    parts.push("this week unchanged");
  }
  return parts.join(" · ");
}

/** Applies every op in order to a copy of the version. The first op that fails stops it. */
export function applyChange(
  version: ProgramVersion,
  change: {
    readonly changes: readonly ChangeOp[];
    readonly effectiveFromWeek: number;
    readonly currentWeek: number | null;
  },
): AppliedChange | Failure {
  const plan = planOf(version);
  const items: Diff["items"] = [];
  for (const [index, op] of change.changes.entries()) {
    const failed = applyOp(op, { state: plan, items, fromWeek: change.effectiveFromWeek, index });
    if (isFailure(failed)) {
      return failed;
    }
  }
  const unscheduled = scheduleProblem(plan, change.changes);
  if (unscheduled !== null) {
    return unscheduled;
  }
  const touched = new Set(items.flatMap((item) => (item.slot_key === null ? [] : [item.slot_key]))).size;
  const thisWeekKept = change.currentWeek !== null && change.effectiveFromWeek > change.currentWeek;
  return {
    plan,
    diff: {
      from_version: version.number,
      to_version: version.number + 1,
      effective_from_week: change.effectiveFromWeek,
      items,
      unchanged: unchangedLine(plan, touched, thisWeekKept),
    },
  };
}
