// One line per program slot: its prescription in house notation, and the next
// target the program's progression rule gives from what was lifted there.
import { styleText } from "@topset/training/setStyle.ts";
import type { AdjustOp } from "@topset/schema/changes.ts";
import type { Prescription, ProgramVersion } from "@topset/schema/program.ts";
import type { LiftHistory } from "@topset/training/exposures.ts";
import { blockWeek } from "@topset/training/periods.ts";
import type { BlockInput } from "@topset/training/periods.ts";
import type { Range } from "@topset/schema/primitives.ts";
import type { DistanceUnit } from "@topset/schema/vocab.ts";
import { distanceText, distanceValue, timeText } from "@topset/training/measures.ts";
import type { Athlete } from "@topset/schema/athlete.ts";
import { linearFor } from "@topset/training/progression/double.ts";
import { nextTarget } from "@topset/training/progression/nextTarget.ts";
import { historyPace } from "@topset/training/progression/pace.ts";
import type { CalibrationState } from "@topset/training/calibration/types.ts";
import type { Exposure as MathExposure, NextTargetResult } from "@topset/training/progression/types.ts";
import { exerciseById } from "./catalog.ts";
import { offsetFor } from "./slotOffset.ts";
import type { CatalogRow } from "./catalog.ts";
import { formatLb } from "@topset/training/display.ts";
import { clock, range } from "./display.ts";
import type { LoggedSession } from "./history.ts";
import type { Setup } from "./setup.ts";

export interface SlotContext {
  readonly version: Pick<ProgramVersion, "progression" | "deload" | "ramp">;
  readonly setup: Setup;
  readonly lifts: LiftHistory;
  /** This program's completed sessions, oldest first. */
  readonly sessions: readonly LoggedSession[];
  readonly block: BlockInput | null;
  /** The week the next session falls in, for the deload. */
  readonly nextWeek: number | null;
  /** Each lift's calibration state, which sets how far a load may move. */
  readonly calibrations: ReadonlyMap<string, { readonly state: CalibrationState }>;
  /** The lifter's experience: a new lifter's barbell compounds progress linearly. */
  readonly experience: Athlete["experience"];
  /** The week and day keys a whole day was made lighter: an early deload or an off day. */
  readonly lighterDays: ReadonlySet<string>;
}

/** "3 upper-a": one week's day of the program. */
function dayOfWeek(week: number, dayKey: string): string {
  return `${String(week)} ${dayKey}`;
}

/**
 * The days a dated change made lighter as a whole: every lift scaled down,
 * as an early deload or an off day does. Progression skips their sessions
 * like a planned deload week's, as the phone does.
 */
export function lighterDays(
  adjustments: readonly { readonly week: number; readonly dayKey: string; readonly changes: readonly AdjustOp[] }[],
): Set<string> {
  const lighter = adjustments.filter((adjustment) =>
    adjustment.changes.some((op) => op.op === "scale_load" && op.slot_key === undefined && op.pct < 0),
  );
  return new Set(lighter.map((adjustment) => dayOfWeek(adjustment.week, adjustment.dayKey)));
}

/** "3 × 6–8 @ 7–8 · 2:30", "3 × 10–12 @ 9 · rest-pause ×2 · 1:30". */
export function prescriptionLine(slot: Prescription, exercise: CatalogRow | undefined, setup: Setup): string {
  const work = slot.reps === null ? measuredWork(slot, exercise) : range(slot.reps);
  const effort = slot.rpe === null ? "" : ` @ ${range(slot.rpe)}`;
  const style = styleText(slot);
  const fallbackRest =
    exercise?.mechanic === "isolation" ? setup.settings.rest_accessory_s : setup.settings.rest_compound_s;
  return `${slot.sets} × ${work}${effort}${style === null ? "" : ` · ${style}`} · ${clock(slot.rest_s ?? fallbackRest)}`;
}

/** A slot without reps: its time or distance, "0:30–1:00" or "40–60 yd". */
function measuredWork(slot: Prescription, exercise: CatalogRow | undefined): string {
  const { target } = slot;
  const scale = exercise?.distance_unit ?? "short";
  if (target.kind === "time") {
    const max = target.max_seconds ?? target.seconds;
    return max === target.seconds ? timeText(max) : `${timeText(target.seconds)}–${timeText(max)}`;
  }
  if (target.kind === "distance") {
    const max = target.max_meters ?? target.meters;
    return max === target.meters
      ? distanceText(max, scale)
      : `${distanceValue(target.meters, scale)}–${distanceText(max, scale)}`;
  }
  return "?";
}

/** "190" in the lifter's unit, "BW" for bodyweight, or "?" when there is no load yet. */
function loadText(loadLb: number | null): string {
  if (loadLb === null) {
    return "?";
  }
  return loadLb === 0 ? "BW" : formatLb(loadLb);
}

function rangeText(value: Range, text: (n: number) => string, bare: (n: number) => string): string {
  return value.min === value.max ? text(value.min) : `${bare(value.min)}–${text(value.max)}`;
}

/** A next target in time or distance: "0:45–1:00", "70 × 50–60 yd", "500 m in 1:58"; null for reps. */
function measuredTargetLine(result: NextTargetResult, scale: DistanceUnit): string | null {
  const seconds = result.seconds ?? null;
  const metres = result.distance_m ?? null;
  const load = result.load_lb === null ? "" : `${loadText(result.load_lb)} × `;
  if (metres !== null) {
    const distance = rangeText(
      metres,
      (m) => distanceText(m, scale),
      (m) => String(distanceValue(m, scale)),
    );
    const goal = seconds === null || result.load_lb !== null ? "" : ` in ${timeText(seconds.min)}`;
    return `${load}${distance}${goal}`;
  }
  return seconds === null ? null : `${load}${rangeText(seconds, timeText, timeText)}`;
}

/** "190 × 6–8", "BW × 8–12", or a time or distance target. */
function targetLine(result: NextTargetResult, scale: DistanceUnit): string {
  const measured = measuredTargetLine(result, scale);
  if (measured !== null) {
    return measured;
  }
  const load = loadText(result.load_lb);
  return result.reps === null ? load : `${load} × ${range(result.reps)}`;
}

/** This slot's past sessions, most recent first, deload weeks and lighter days marked. */
function slotHistory(slot: Prescription, context: SlotContext): MathExposure[] {
  const deloadWeeks = context.version.deload?.weeks ?? [];
  return context.sessions
    .flatMap((session) => {
      const entry = session.exercises.find((e) => e.slot_key === slot.slot_key);
      if (entry === undefined) {
        return [];
      }
      const week = blockWeek(context.block, session.local_date);
      const lighter =
        week !== null && session.day_key !== null && context.lighterDays.has(dayOfWeek(week, session.day_key));
      const deload = week !== null && (deloadWeeks.includes(week) || lighter);
      return [{ local_date: session.local_date, sets: entry.sets, deload }];
    })
    .toReversed();
}

function deloadNext(slot: Prescription, context: SlotContext) {
  const deload = context.version.deload;
  if (deload === null || context.nextWeek === null || !deload.weeks.includes(context.nextWeek)) {
    return null;
  }
  // A percent in a ramping program already has its lighter week written in.
  const isWritten = context.version.ramp && slot.target.kind === "pct_e1rm";
  return { sets_delta: deload.sets_delta, load_pct: isWritten ? 0 : deload.load_pct };
}

/** What the slot's progression rule gives next, or null for an exercise outside the catalog. */
export function slotTarget(slot: Prescription, context: SlotContext): NextTargetResult | null {
  const exercise = exerciseById(slot.exercise_id);
  if (exercise === undefined) {
    return null;
  }
  const base = {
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
  };
  return nextTarget({
    ...base,
    rule: slot.progression ?? context.version.progression,
    pace_pct_per_week: historyPace(base, context.experience, exercise.mechanic),
    current_load_lb: null,
    e1rm_lb: context.lifts.get(slot.exercise_id)?.at(-1)?.e1rm_lb ?? null,
    gym: context.setup.gym,
    steps: context.setup.settings.steps_lb,
    deload_next: deloadNext(slot, context),
    calibration_state: context.calibrations.get(slot.exercise_id)?.state ?? "calibrated",
    linear: linearFor(context.experience, exercise),
    rating_offset: offsetFor(context),
  });
}

/** The slot's next target and why, or null for an exercise outside the catalog. */
export function slotNext(slot: Prescription, context: SlotContext): { display: string; because: string | null } | null {
  const result = slotTarget(slot, context);
  if (result === null) {
    return null;
  }
  const scale = exerciseById(slot.exercise_id)?.distance_unit ?? "short";
  return { display: targetLine(result, scale), because: result.because };
}
