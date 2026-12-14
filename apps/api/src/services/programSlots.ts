// One line per program slot: its prescription in house notation, and the next
// target the program's progression rule gives from what was lifted there.
import type { Prescription, ProgramVersion } from "@topset/schema/program.ts";
import type { LiftHistory } from "@topset/training/exposures.ts";
import { blockWeek } from "@topset/training/periods.ts";
import type { BlockInput } from "@topset/training/periods.ts";
import { nextTarget } from "@topset/training/progression/nextTarget.ts";
import type { CalibrationState } from "@topset/training/calibration/types.ts";
import type { Exposure as MathExposure, NextTargetResult } from "@topset/training/progression/types.ts";
import { exerciseById } from "./catalog.ts";
import type { CatalogRow } from "./catalog.ts";
import { clock, num, range } from "./display.ts";
import type { LoggedSession } from "./history.ts";
import type { Setup } from "./setup.ts";

export interface SlotContext {
  readonly version: Pick<ProgramVersion, "progression" | "deload">;
  readonly setup: Setup;
  readonly lifts: LiftHistory;
  /** This program's completed sessions, oldest first. */
  readonly sessions: readonly LoggedSession[];
  readonly block: BlockInput | null;
  /** The week the next session falls in, for the deload. */
  readonly nextWeek: number | null;
  /** Each lift's calibration state, which sets how far a load may move. */
  readonly calibrations: ReadonlyMap<string, { readonly state: CalibrationState }>;
}

/** "3 × 6–8 @ 7–8 · 2:30". */
export function prescriptionLine(slot: Prescription, exercise: CatalogRow | undefined, setup: Setup): string {
  const work =
    slot.reps === null && slot.target.kind === "time"
      ? `${slot.target.seconds}s`
      : range(slot.reps ?? { min: 0, max: 0 });
  const effort = slot.rpe === null ? "" : ` @ ${range(slot.rpe)}`;
  const fallbackRest =
    exercise?.mechanic === "isolation" ? setup.settings.rest_accessory_s : setup.settings.rest_compound_s;
  return `${slot.sets} × ${work}${effort} · ${clock(slot.rest_s ?? fallbackRest)}`;
}

/** "190", "BW" for bodyweight, or "?" when there is no load yet. */
function loadText(loadLb: number | null): string {
  if (loadLb === null) {
    return "?";
  }
  return loadLb === 0 ? "BW" : num(loadLb);
}

/** "190 × 6–8", "BW × 8–12", "60s". */
function targetLine(result: NextTargetResult): string {
  const load = loadText(result.load_lb);
  return result.reps === null ? load : `${load} × ${range(result.reps)}`;
}

/** This slot's past sessions, most recent first, deload weeks marked. */
function slotHistory(slot: Prescription, context: SlotContext): MathExposure[] {
  const deloadWeeks = context.version.deload?.weeks ?? [];
  return context.sessions
    .flatMap((session) => {
      const entry = session.exercises.find((e) => e.slot_key === slot.slot_key);
      if (entry === undefined) {
        return [];
      }
      const week = blockWeek(context.block, session.local_date);
      return [
        { local_date: session.local_date, sets: entry.sets, deload: week !== null && deloadWeeks.includes(week) },
      ];
    })
    .toReversed();
}

function deloadNext(context: SlotContext) {
  const deload = context.version.deload;
  if (deload === null || context.nextWeek === null || !deload.weeks.includes(context.nextWeek)) {
    return null;
  }
  return { sets_delta: deload.sets_delta, load_pct: deload.load_pct };
}

/** The slot's next target and why, or null for an exercise outside the catalog. */
export function slotNext(slot: Prescription, context: SlotContext): { display: string; because: string | null } | null {
  const exercise = exerciseById(slot.exercise_id);
  if (exercise === undefined) {
    return null;
  }
  const result = nextTarget({
    rule: slot.progression ?? context.version.progression,
    prescription: {
      sets: slot.sets,
      reps: slot.reps,
      rpe: slot.rpe,
      target: slot.target,
      scheme: slot.scheme,
      step_lb: slot.step_lb,
    },
    exercise,
    history: slotHistory(slot, context),
    current_load_lb: null,
    e1rm_lb: context.lifts.get(slot.exercise_id)?.at(-1)?.e1rm_lb ?? null,
    gym: context.setup.gym,
    steps: context.setup.settings.steps_lb,
    deload_next: deloadNext(context),
    calibration_state: context.calibrations.get(slot.exercise_id)?.state ?? "calibrated",
  });
  return { display: targetLine(result), because: result.because };
}
