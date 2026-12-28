// Dates in the athlete's time zone, and the program run that named periods
// ("this_block", "Week 3") are measured against. The period math itself is
// packages/training's resolvePeriod and compareSpan.
import { resolvePeriod } from "@topset/training/periods.ts";
import type { BlockInput, PeriodInput, Span } from "@topset/training/periods.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import type { ActiveProgram } from "./programs.ts";

/** The athlete's local date at an instant: "2026-12-15". */
export function localDate(at: Date, tz: string): string {
  return new Intl.DateTimeFormat("en-CA", { timeZone: tz, year: "numeric", month: "2-digit", day: "2-digit" }).format(
    at,
  );
}

/** The hour of the day where they live, 0 to 23. */
export const localHour = (at: Date, tz: string): number =>
  Number(new Intl.DateTimeFormat("en-GB", { timeZone: tz, hour: "2-digit", hourCycle: "h23" }).format(at));

/** A started program's run, or null for a draft or no program. */
export function blockOf(found: ActiveProgram | null): BlockInput | null {
  const start = found?.program.started_on ?? null;
  if (found === null || start === null) {
    return null;
  }
  return {
    start,
    weeks: found.version.weeks,
    deload_weeks: found.version.deload?.weeks ?? [],
    resumes: found.program.resumes,
    ended_on: found.program.ended_on ?? undefined,
  };
}

/**
 * The span a period means today, or a not_found failure for a block period
 * with no started program. `block` is the program the period is about: the
 * last one for last_block, else the active one.
 */
export function spanOf(period: PeriodInput, today: string, block: BlockInput | null): Span | Failure {
  const span = resolvePeriod({ period, today, block, previous_block: block });
  if (span !== null) {
    return span;
  }
  return failure("not_found", {
    message:
      period === "last_block"
        ? "No earlier program run is recorded, so there is no last program."
        : "No program has started, so there is nothing to read.",
    fix: 'Use a period such as "last_28_days", or { from, to } dates.',
  });
}
