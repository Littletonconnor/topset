// A ProgramChange applied to a version: the next version's content and the
// diff the review card draws. Used when an AI proposes the change, and again
// when the lifter accepts it.
import type { Diff } from "@topset/schema/audit.ts";
import type { ChangeOp } from "@topset/schema/changes.ts";
import type { ProgramVersion } from "@topset/schema/program.ts";
import { type Failure, isFailure } from "./failures.ts";
import { applySlotOp, type Context, isSlotOp, type PlanState } from "./program-apply.ts";
import { applyDayOp } from "./program-apply-days.ts";
import { plural } from "./display.ts";

const applyOp = (op: ChangeOp, context: Context): Failure | null =>
  isSlotOp(op) ? applySlotOp(op, context) : applyDayOp(op, context);

export function planOf(version: Pick<ProgramVersion, "days" | "weeks" | "deload" | "progression">): PlanState {
  return structuredClone({
    days: version.days,
    weeks: version.weeks,
    deload: version.deload,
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
  if (thisWeekKept) parts.push("this week unchanged");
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
    if (isFailure(failed)) return failed;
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
