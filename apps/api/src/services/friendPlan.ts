// How many workouts a lifter plans in a span: the running program's days, or
// the days a week they usually train. Friends' bars and races count against it.
import { daysBetween } from "@topset/training/weeks.ts";
import type { PlanSource } from "./friendFigures.ts";
import { blockOf } from "./periods.ts";
import { plannedDays } from "./plan.ts";

/** Days the program running now plans in a span; null when it plans none there. */
export function programmedIn(plan: PlanSource, span: { from: string; to: string }): number | null {
  const block = blockOf(plan.active);
  if (plan.active === null || block === null) {
    return null;
  }
  const days = plannedDays({ version: plan.active.version, block }, span);
  // On any days every session sits on its week's first day, so count sessions, not dates.
  const count = plan.active.version.schedule === "any_days" ? days.length : new Set(days.map((d) => d.date)).size;
  return count > 0 ? count : null;
}

/** Days planned in a span, or the usual days a week cut to its length; null with neither. */
export function plannedIn(plan: PlanSource, span: { from: string; to: string }): number | null {
  const programmed = programmedIn(plan, span);
  if (programmed !== null) {
    return programmed;
  }
  const usual = Math.round((plan.usualDays * (daysBetween(span.from, span.to) + 1)) / 7);
  return plan.usualDays === 0 ? null : Math.max(1, usual);
}
