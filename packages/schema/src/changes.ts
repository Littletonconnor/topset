// Edits an AI or a person sends against a program version, addressed by the
// stable keys from get_program, and one-off tweaks to a single planned session.
import { z } from "zod";
import { ExerciseID, ProgramID } from "./ids.ts";
import { DayKey, Lb, LocalDate, SlotKey, Weekday } from "./primitives.ts";
import { Deload, PrescriptionFields, PrescriptionSpec, ProgramDaySpec, ProgressionRule, Schedule } from "./program.ts";

export const SwapExerciseOp = z
  .object({
    op: z.literal("swap_exercise"),
    slot_key: SlotKey,
    exercise_id: ExerciseID,
    with: PrescriptionFields.pick({ sets: true, reps: true, target: true, rpe: true, rest_s: true })
      .partial()
      .optional()
      .describe(
        "Fields to change with the swap. Left out, the slot keeps its sets, reps and RPE; a load, bodyweight or assist target becomes an RPE target, because a load never carries to another lift, and the app finds the new lift's weight.",
      ),
  })
  .describe("Puts another exercise in a slot, keeping its slot_key.");
export const UpdatePrescriptionOp = z
  .object({
    op: z.literal("update_prescription"),
    slot_key: SlotKey,
    set: PrescriptionFields.omit({ slot_key: true, exercise_id: true })
      .partial()
      .describe(
        "Only the fields to change, such as { reps: { min: 5, max: 8 } }. A field you change holds in every week from then on: by_week entries lose it unless you send by_week too, and null makes every week the same. A change to sets, reps, scheme or the target's weight also makes every set the same unless you send by_set too.",
      ),
  })
  .describe("Changes a slot's sets, reps, target, RPE or rest.");
export const AddExerciseOp = z.object({
  op: z.literal("add_exercise"),
  day_key: DayKey,
  after_slot_key: SlotKey.nullable().describe("The slot it follows; null puts it first in the day."),
  prescription: PrescriptionSpec,
});
export const RemoveExerciseOp = z.object({ op: z.literal("remove_exercise"), slot_key: SlotKey });
export const ReorderOp = z.object({ op: z.literal("reorder"), day_key: DayKey, slot_keys: z.array(SlotKey).min(1) });
export const UpdateDayOp = z.object({
  op: z.literal("update_day"),
  day_key: DayKey,
  name: z.string().min(1).max(24).optional(),
  weekday: Weekday.nullable()
    .optional()
    .describe("Moves the day to this weekday from effective_from_week on. null only on an any_days program."),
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
  program_id: ProgramID.describe("The active program's id, from get_program."),
  base_version: z
    .number()
    .int()
    .min(1)
    .describe(
      "program.version from the get_program you read. If the program moved on, the call fails with stale_base_version.",
    ),
  effective_from_week: z
    .number()
    .int()
    .min(1)
    .optional()
    .describe(
      "The program week the change starts. Left out, next week; the current week is allowed, a finished one is not.",
    ),
  changes: z
    .array(ChangeOp)
    .min(1)
    .max(20)
    .describe("Every edit for this request in one list: a new proposal replaces your earlier pending one."),
});

/** Without slot_key, applies to every lift in the session. */
export const ScaleLoadOp = z.object({
  op: z.literal("scale_load"),
  slot_key: SlotKey.optional().describe("One lift; left out, every lift in the session."),
  pct: z.number().int().min(-30).max(10).describe("Percent change to the planned loads, such as -10."),
});
export const ChangeSetsOp = z.object({
  op: z.literal("change_sets"),
  slot_key: SlotKey.optional().describe("One lift; left out, every lift in the session."),
  delta: z
    .number()
    .int()
    .min(-3)
    .max(2)
    .describe("Sets to add or take away per lift, such as -1. A lift keeps at least 1."),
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
export const MoveDayOp = z.object({
  op: z.literal("move_day"),
  to: LocalDate.describe("The new date, today or later, in the same program week."),
});

/** One lift from another day of the program joins this session for that week, at the weight it would open at anyway. */
export const AddFromDayOp = z.object({
  op: z.literal("add_from_day"),
  from_day: DayKey.describe("The day the lift comes from, such as one the lifter missed."),
  slot_key: SlotKey.describe("The lift on that day."),
  sets: z.number().int().min(1).max(6),
});

export const AdjustOp = z.discriminatedUnion("op", [
  ScaleLoadOp,
  ChangeSetsOp,
  SetLoadOp,
  AdjustSwapExerciseOp,
  SkipExerciseOp,
  SkipDayOp,
  MoveDayOp,
  AddFromDayOp,
]);

/** A one-off tweak to one planned session. No new version; next targets are unaffected. */
export const SessionAdjustment = z.object({
  date: LocalDate.describe(
    "The planned session's date, today or later, YYYY-MM-DD in the lifter's time zone. get_program's position.next_session gives the next one.",
  ),
  day_key: DayKey.optional().describe("Left out, the day planned on that date."),
  changes: z
    .array(AdjustOp)
    .min(1)
    .max(10)
    .describe(
      "Lighter: scale_load and change_sets with no slot_key. A rest day: skip_day alone. Another day: move_day. A lift from another day of the program: add_from_day.",
    ),
});

export type ChangeOp = z.infer<typeof ChangeOp>;
export type ProgramChange = z.infer<typeof ProgramChange>;
export type AdjustOp = z.infer<typeof AdjustOp>;
export type SessionAdjustment = z.infer<typeof SessionAdjustment>;
