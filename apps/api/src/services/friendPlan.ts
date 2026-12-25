// How many workouts a lifter plans in a span: the running program's days, or
// the days a week they usually train. Friends' bars and races count against it.
import { addDays, daysBetween } from "@topset/training/weeks.ts";
import type { PlanSource } from "./friendFigures.ts";
import { blockOf } from "./periods.ts";
import { plannedDays } from "./plan.ts";
import type { PlannedDay } from "./plan.ts";

interface Span {
  readonly from: string;
  readonly to: string;
}

/** The sessions the program running now plans in a span. */
function programmed(plan: PlanSource, span: Span): PlannedDay[] {
  const block = blockOf(plan.active);
  return plan.active === null || block === null ? [] : plannedDays({ version: plan.active.version, block }, span);
}

/**
 * What a span plans, from the count its sessions give. On any days every
 * session sits on its week's first day, so part of a week would hold all of
 * them or none: it takes its share of a whole one instead.
 */
function shareOf(plan: PlanSource, span: Span, count: (days: readonly PlannedDay[]) => number): number | null {
  const length = daysBetween(span.from, span.to) + 1;
  const part = plan.active?.version.schedule === "any_days" && length < 7;
  const total = count(programmed(plan, part ? { from: span.from, to: addDays(span.from, 6) } : span));
  if (total === 0) {
    return null;
  }
  return part ? Math.max(1, Math.round((total * length) / 7)) : total;
}

/** Working sets the program running now plans in a span; null when it plans none there. */
export function programmedSetsIn(plan: PlanSource, span: Span): number | null {
  return shareOf(plan, span, (days) => days.reduce((sum, day) => sum + day.sets, 0));
}

/** Days the program running now plans in a span; null when it plans none there. */
export function programmedIn(plan: PlanSource, span: Span): number | null {
  const anyDays = plan.active?.version.schedule === "any_days";
  return shareOf(plan, span, (days) => (anyDays ? days.length : new Set(days.map((d) => d.date)).size));
}

/** Days planned in a span, or the usual days a week cut to its length; null with neither. */
export function plannedIn(plan: PlanSource, span: Span): number | null {
  const days = programmedIn(plan, span);
  if (days !== null) {
    return days;
  }
  const usual = Math.round((plan.usualDays * (daysBetween(span.from, span.to) + 1)) / 7);
  return plan.usualDays === 0 ? null : Math.max(1, usual);
}
