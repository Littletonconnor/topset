// get_sessions' `adjusted`: the active program's dated changes that fall in a
// period, so an AI reading back a week sees the rest day, the moved day and
// the lighter day beside the sessions that were logged, with the reason.
import type { GetProgramOutput } from "@topset/schema/mcp/readPlan.ts";
import type { Span } from "@topset/training/periods.ts";
import type { z } from "zod";
import type { Caller, Deps } from "./caller.ts";
import { exerciseNames } from "./customExercises.ts";
import { loadDayAdjustments } from "./dayAdjustments.ts";
import { blockOf } from "./periods.ts";
import { adjustedDays } from "./programAdjustments.ts";
import type { ActiveProgram } from "./programs.ts";

type Adjusted = z.input<typeof GetProgramOutput>["adjusted"][number];

const within = (date: string | null, span: Pick<Span, "from" | "to">): boolean =>
  date !== null && date >= span.from && date <= span.to;

/** Every adjusted day of the active program planned or run in the span, oldest first. */
export async function datedAdjustments(
  { deps, caller }: { readonly deps: Deps; readonly caller: Caller },
  active: ActiveProgram | null,
  span: Pick<Span, "from" | "to">,
): Promise<Adjusted[]> {
  const block = blockOf(active);
  if (active === null || block === null) {
    return [];
  }
  const adjustments = await loadDayAdjustments(deps, caller, active.program.id);
  if (adjustments.length === 0) {
    return [];
  }
  const slotIds = active.version.days.flatMap((day) => day.prescriptions.map((slot) => slot.exercise_id));
  const swapIds = adjustments.flatMap((a) =>
    a.changes.flatMap((op) => (op.op === "swap_exercise" ? [op.exercise_id] : [])),
  );
  const names = await exerciseNames(deps, caller, [...slotIds, ...swapIds]);
  const scope = { version: active.version, block, adjustments };
  return adjustedDays(scope, 1, names).filter((day) => within(day.planned_on, span) || within(day.runs_on, span));
}
