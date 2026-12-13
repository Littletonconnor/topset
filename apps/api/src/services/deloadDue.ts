// Whether a deload week is due: offered, never forced. Two or more lifts
// stalling in the same window, or 5 accumulation weeks with no deload in
// the program and none planned next week.
import type { GetTrainingSummaryOutput } from "@topset/schema/mcp/readSummary.ts";
import type { LiftFigures } from "@topset/training/liftSummary.ts";
import type { z } from "zod";
import { exerciseById } from "./catalog.ts";

type Output = z.input<typeof GetTrainingSummaryOutput>["deload"];

/** Accumulation weeks a block runs before a deload is due. */
export const ACCUMULATION_WEEKS = 5;
/** Stalled lifts in one window that make an early deload worth offering. */
export const STALLS_FOR_DELOAD = 2;

const DELOAD_WEEK = "half the sets, 10% lighter, RPE 6 or lower";

export interface ProgramWeeks {
  /** The block week the period ends in. */
  readonly week: number;
  /** Planned deload weeks. */
  readonly deloads: readonly number[];
}

function names(ids: readonly string[]): string {
  const all = ids.map((id) => exerciseById(id)?.name ?? id);
  return all.length <= 2 ? all.join(" and ") : `${all.slice(0, -1).join(", ")} and ${all.at(-1) ?? ""}`;
}

function weeksDue(program: ProgramWeeks | null): string | null {
  if (program === null || program.deloads.includes(program.week) || program.deloads.includes(program.week + 1)) {
    return null;
  }
  const last = Math.max(0, ...program.deloads.filter((w) => w < program.week));
  const done = program.week - 1 - last;
  if (done < ACCUMULATION_WEEKS) {
    return null;
  }
  return `${done} weeks of training since the last deload, and none planned next week. A deload week is due: ${DELOAD_WEEK}.`;
}

export function deloadDue(
  lifts: readonly Pick<LiftFigures, "exercise_id" | "flags">[],
  program: ProgramWeeks | null,
): Output {
  const stalled = lifts.filter((lift) => lift.flags.stall).map((lift) => lift.exercise_id);
  if (stalled.length >= STALLS_FOR_DELOAD) {
    return {
      due: true,
      reason: "stalls",
      display: `${names(stalled)} stalled. An early deload week could help: ${DELOAD_WEEK}.`,
    };
  }
  const weeks = weeksDue(program);
  return weeks === null ? { due: false, reason: null, display: null } : { due: true, reason: "weeks", display: weeks };
}
