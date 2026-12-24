// How many workouts a lifter plans in a span: the running program's days, or
// the days a week they usually train. Friends' bars and races count against it.
import { daysBetween } from "@topset/training/weeks.ts";
import type { PlanSource } from "./friendFigures.ts";
import { blockOf } from "./periods.ts";
import { plannedDays } from "./plan.ts";
import type { PlannedDay } from "./plan.ts";

/** The sessions the program running now plans in a span. */
function programmed(plan: PlanSource, span: { from: string; to: string }): PlannedDay[] {
  const block = blockOf(plan.active);
  return plan.active === null || block === null ? [] : plannedDays({ version: plan.active.version, block }, span);
}

/** Working sets the program running now plans in a span; null when it plans none there. */
export function programmedSetsIn(plan: PlanSource, span: { from: string; to: string }): number | null {
  const sets = programmed(plan, span).reduce((sum, day) => sum + day.sets, 0);
  return sets > 0 ? sets : null;
}

/** Days the program running now plans in a span; null when it plans none there. */
export function programmedIn(plan: PlanSource, span: { from: string; to: string }): number | null {
  const days = programmed(plan, span);
  // On any days every session sits on its week's first day, so count sessions, not dates.
  const count = plan.active?.version.schedule === "any_days" ? days.length : new Set(days.map((d) => d.date)).size;
  return count > 0 ? count : null;
}

/** Days planned in a span, or the usual days a week cut to its length; null with neither. */
export function plannedIn(plan: PlanSource, span: { from: string; to: string }): number | null {
  const days = programmedIn(plan, span);
  if (days !== null) {
    return days;
  }
  const usual = Math.round((plan.usualDays * (daysBetween(span.from, span.to) + 1)) / 7);
  return plan.usualDays === 0 ? null : Math.max(1, usual);
}
