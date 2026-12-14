// The program's schedule: set weekdays, or the days in order on any days.
// set_schedule switches it, and once a change's ops have run the days are
// settled against it.
import type { ChangeOp } from "@topset/schema/changes.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import type { Handler, PlanState } from "./programApply.ts";
import { scheduleLine } from "./programDisplay.ts";

export const setSchedule: Handler<"set_schedule"> = (op, context) => {
  context.items.push({
    kind: "schedule_changed",
    where: "All days",
    slot_key: null,
    from: scheduleLine(context.state.schedule, context.state.days.length),
    to: scheduleLine(op.schedule, context.state.days.length),
  });
  context.state.schedule = op.schedule;
  return null;
};

/**
 * Settles the days against the schedule once every op has run: a program on
 * any days keeps no weekdays, and a change that sets weekdays back needs one
 * for every day.
 */
export function scheduleProblem(plan: PlanState, changes: readonly ChangeOp[]): Failure | null {
  if (plan.schedule === "any_days") {
    for (const day of plan.days) {
      day.weekday = null;
    }
    return null;
  }
  const missing = plan.days.find((day) => day.weekday === null);
  if (missing !== undefined && changes.some((op) => op.op === "set_schedule")) {
    return failure("invalid_input", {
      message: `${missing.name} has no weekday, and set days needs one for every day.`,
      fix: "Add an update_day with a weekday for each day in the same change.",
    });
  }
  return null;
}
