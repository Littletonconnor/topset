// Edits an AI or a person sends against a program version, addressed by the
// stable keys from get_program, and one-off tweaks to a single planned session.
import { z } from "zod";
import { ExerciseID, ProgramID } from "./ids.ts";
import { DayKey, Lb, LocalDate, SlotKey, Weekday } from "./primitives.ts";
import { Deload, PrescriptionFields, PrescriptionSpec, ProgramDaySpec, ProgressionRule, Schedule } from "./program.ts";

export const SwapExerciseOp = z.object({
  op: z.literal("swap_exercise"),
  slot_key: SlotKey,
  exercise_id: ExerciseID,
  with: PrescriptionFields.pick({ sets: true, reps: true, target: true, rpe: true, rest_s: true }).partial().optional(),
});
export const UpdatePrescriptionOp = z.object({
  op: z.literal("update_prescription"),
  slot_key: SlotKey,
  set: PrescriptionFields.omit({ slot_key: true, exercise_id: true }).partial(),
});
export const AddExerciseOp = z.object({
  op: z.literal("add_exercise"),
  day_key: DayKey,
  /** null = first in the day. */
  after_slot_key: SlotKey.nullable(),
  prescription: PrescriptionSpec,
});
export const RemoveExerciseOp = z.object({ op: z.literal("remove_exercise"), slot_key: SlotKey });
export const ReorderOp = z.object({ op: z.literal("reorder"), day_key: DayKey, slot_keys: z.array(SlotKey).min(1) });
export const UpdateDayOp = z.object({
  op: z.literal("update_day"),
  day_key: DayKey,
  name: z.string().min(1).max(24).optional(),
  weekday: Weekday.nullable().optional(),
});
export const AddDayOp = z.object({ op: z.literal("add_day"), day: ProgramDaySpec });
export const RemoveDayOp = z.object({ op: z.literal("remove_day"), day_key: DayKey });
export const SetDeloadOp = z.object({ op: z.literal("set_deload"), deload: Deload.nullable() });
export const SetWeeksOp = z.object({ op: z.literal("set_weeks"), weeks: z.number().int().min(1).max(26) });
export const SetProgressionOp = z.object({ op: z.literal("set_progression"), progression: ProgressionRule });
/** any_days clears every weekday; set_days needs an update_day with a weekday for each day in the same change. */
export const SetScheduleOp = z.object({ op: z.literal("set_schedule"), schedule: Schedule });

export const ChangeOp = z.discriminatedUnion("op", [
  SwapExerciseOp,
  UpdatePrescriptionOp,
  AddExerciseOp,
  RemoveExerciseOp,
  ReorderOp,
  UpdateDayOp,
  AddDayOp,
  RemoveDayOp,
  SetDeloadOp,
  SetWeeksOp,
  SetProgressionOp,
  SetScheduleOp,
]);

/** Accepting it writes the next version from effective_from_week. */
export const ProgramChange = z.object({
  program_id: ProgramID,
  /** The version number that was read. A mismatch is stale_base_version. */
  base_version: z.number().int().min(1),
  /** Defaults to next week. Never a finished week. */
  effective_from_week: z.number().int().min(1).optional(),
  changes: z.array(ChangeOp).min(1).max(20),
});

/** Without slot_key, applies to every lift in the session. */
export const ScaleLoadOp = z.object({
  op: z.literal("scale_load"),
  slot_key: SlotKey.optional(),
  pct: z.number().int().min(-30).max(10),
});
export const ChangeSetsOp = z.object({
  op: z.literal("change_sets"),
  slot_key: SlotKey.optional(),
  delta: z.number().int().min(-3).max(2),
});
export const SetLoadOp = z.object({ op: z.literal("set_load"), slot_key: SlotKey, load_lb: Lb });
export const AdjustSwapExerciseOp = z.object({
  op: z.literal("swap_exercise"),
  slot_key: SlotKey,
  exercise_id: ExerciseID,
});
export const SkipExerciseOp = z.object({ op: z.literal("skip_exercise"), slot_key: SlotKey });
/** A rest day: the whole session is not done that week. The only op in its adjustment. */
export const SkipDayOp = z.object({ op: z.literal("skip_day") });
/** The session moves to another date in the same program week, today or later. Other ops may join it. */
export const MoveDayOp = z.object({ op: z.literal("move_day"), to: LocalDate });

export const AdjustOp = z.discriminatedUnion("op", [
  ScaleLoadOp,
  ChangeSetsOp,
  SetLoadOp,
  AdjustSwapExerciseOp,
  SkipExerciseOp,
  SkipDayOp,
  MoveDayOp,
]);

/** A one-off tweak to one planned session. No new version; next targets are unaffected. */
export const SessionAdjustment = z.object({
  /** A planned training day, today or later. */
  date: LocalDate,
  /** Defaults to the day planned on that date. */
  day_key: DayKey.optional(),
  changes: z.array(AdjustOp).min(1).max(10),
});

export type ChangeOp = z.infer<typeof ChangeOp>;
export type ProgramChange = z.infer<typeof ProgramChange>;
export type AdjustOp = z.infer<typeof AdjustOp>;
export type SessionAdjustment = z.infer<typeof SessionAdjustment>;
