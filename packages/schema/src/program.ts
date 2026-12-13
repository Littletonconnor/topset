// The plan: rules, prescriptions, days, and the frozen versions they live in.
import { z } from "zod";
import { Actor, rowMeta } from "./attribution.ts";
import { ExerciseID, ProgramID, ProposalID, SessionID, VersionID } from "./ids.ts";
import { DayKey, Goal, Lb, LocalDate, Range, Reason, SlotKey, Weekday } from "./primitives.ts";

export const ProgressionDouble = z.object({
  kind: z.literal("double"),
  /** Bottom of the range missed this many times at one load → miss_action. */
  miss_limit: z.number().int().min(1).max(4).default(2),
  miss_action: z.enum(["hold", "drop_5", "drop_10"]).default("hold"),
});
/** Loads change only when the lifter or an accepted Proposal changes them. */
export const ProgressionFixed = z.object({ kind: z.literal("fixed") });
/** No automatic change; the AI proposes loads weekly, and the fallback runs after 10 quiet days. */
export const ProgressionAi = z.object({
  kind: z.literal("ai"),
  fallback: z.enum(["double", "fixed"]).default("double"),
});
export const ProgressionRule = z.discriminatedUnion("kind", [ProgressionDouble, ProgressionFixed, ProgressionAi]);

export const TargetLoad = z.object({ kind: z.literal("load"), load_lb: Lb });
export const TargetPctE1rm = z.object({ kind: z.literal("pct_e1rm"), pct: z.number().min(40).max(100) });
/** Pick a load that lands the prescribed RPE. */
export const TargetRpe = z.object({ kind: z.literal("rpe") });
export const TargetBodyweight = z.object({ kind: z.literal("bodyweight"), added_lb: Lb.nullable().default(null) });
export const TargetTime = z.object({ kind: z.literal("time"), seconds: z.number().int().min(5) });
export const Target = z.discriminatedUnion("kind", [
  TargetLoad,
  TargetPctE1rm,
  TargetRpe,
  TargetBodyweight,
  TargetTime,
]);

/**
 * A prescription's fields without defaults. Patches (update_prescription,
 * swap_exercise's `with`) are built from this, so a field left out of a patch
 * stays as it was instead of being reset to its default.
 */
export const PrescriptionFields = z.object({
  slot_key: SlotKey,
  exercise_id: ExerciseID,
  /** "A" pairs A1 and A2 in order. */
  superset: z.string().length(1).nullable(),
  /** Working sets. */
  sets: z.number().int().min(1).max(10),
  /** {min: 6, max: 8}; min = max for fixed reps; null for timed work. */
  reps: Range.nullable(),
  amrap_last: z.boolean(),
  target: Target,
  /** Target effort {min: 7, max: 8}. */
  rpe: Range.nullable(),
  /** top_backoff: one top set, the rest at −backoff_pct. */
  scheme: z.enum(["straight", "top_backoff"]),
  backoff_pct: z.number().int().min(5).max(30).nullable(),
  /** null = the Settings default for the exercise's mechanic. */
  rest_s: z.number().int().min(15).max(600).nullable(),
  /** null = the Gym step for the loading type. */
  step_lb: Lb.nullable(),
  /** Overrides the program's rule for this slot only. */
  progression: ProgressionRule.nullable(),
  warmups: z.enum(["auto", "none", "custom"]),
  note: z.string().max(140).nullable(),
});

const fields = PrescriptionFields.shape;

/** One exercise's plan inside a day. Displays as 3 × 6–8 @ 8 · 185 lb · 2:30. */
export const Prescription = PrescriptionFields.extend({
  superset: fields.superset.default(null),
  amrap_last: fields.amrap_last.default(false),
  rpe: fields.rpe.default(null),
  scheme: fields.scheme.default("straight"),
  backoff_pct: fields.backoff_pct.default(null),
  rest_s: fields.rest_s.default(null),
  step_lb: fields.step_lb.default(null),
  progression: fields.progression.default(null),
  warmups: fields.warmups.default("auto"),
  note: fields.note.default(null),
});

/** "Push A" on Wednesday. Array order is the order in the week (from the program's first day) and in the day. */
export const ProgramDay = z.object({
  day_key: DayKey,
  name: z.string().min(1).max(24),
  /** null = any day, done in order. */
  weekday: Weekday.nullable(),
  prescriptions: z.array(Prescription).min(1).max(15),
});

export const Deload = z.object({
  weeks: z.array(z.number().int().min(1)).min(1),
  sets_delta: z.number().int().min(-3).max(0).default(-1),
  load_pct: z.number().int().min(-30).max(0).default(-10),
});

/** A prescription as sent by a person or an AI: the server assigns slot_key from the day. */
export const PrescriptionSpec = Prescription.partial({ slot_key: true });

/** A day as sent: the server fills day_key from the name. */
export const ProgramDaySpec = ProgramDay.extend({ prescriptions: z.array(PrescriptionSpec).min(1).max(15) }).partial({
  day_key: true,
});

/** What a person or an AI sends to create a program. */
export const ProgramSpec = z.object({
  name: z.string().min(1).max(60),
  goal: Goal,
  weeks: z.number().int().min(1).max(26),
  /** Any day from today on: week 1 starts that day. Defaults to next Monday. */
  start_on: LocalDate.optional().describe(
    "First day of week 1, YYYY-MM-DD: any day from today on, today included. Each week runs 7 days from it, so a Sunday start runs Sunday to Saturday; put day 1 of the split on that weekday. Left out, the program starts next Monday.",
  ),
  deload: Deload.nullable().default(null),
  /** Topset works out each week's RPE and sets; see topset://methodology. */
  ramp: z
    .boolean()
    .default(false)
    .describe(
      "Ramp the block: each slot's RPE climbs about a point by the end of every run of weeks between deloads, and a muscle gains a set a week while every exercise for it meets its target, up to 20 a week. Write week 1; Topset works out the rest.",
    ),
  progression: ProgressionRule.default({ kind: "double", miss_limit: 2, miss_action: "hold" }),
  days: z.array(ProgramDaySpec).min(1).max(7),
});

/** The named plan. One active at a time; a draft exists only while a new-program Proposal is pending. */
export const Program = z.object({
  id: ProgramID,
  ...rowMeta,
  name: z.string().min(1).max(60),
  goal: Goal,
  status: z.enum(["draft", "active", "inactive", "ended"]),
  current_version_id: VersionID,
  /** The first day of week 1, any weekday. Week n = whole weeks since, plus 1. */
  started_on: LocalDate.nullable(),
  ended_on: LocalDate.nullable(),
  /** Display only: "Built by ChatGPT". */
  origin: z.enum(["built", "ai", "import"]),
});

/** A frozen snapshot. Never edited: every change writes the next number. */
export const ProgramVersion = z.object({
  id: VersionID,
  ...rowMeta,
  program_id: ProgramID,
  /** 1, 2, 3 … shown as "version 4". */
  number: z.number().int().min(1),
  /** null for v1. */
  parent_version_id: VersionID.nullable(),
  weeks: z.number().int().min(1).max(26),
  deload: Deload.nullable(),
  /** RPE and sets climb through the block (blockRamp in packages/training). */
  ramp: z.boolean().default(false),
  progression: ProgressionRule,
  /** Earlier weeks keep the older version, so history stays true. */
  effective_from_week: z.number().int().min(1),
  /** Required when an AI made it. */
  reason: Reason.nullable(),
  proposal_id: ProposalID.nullable(),
  /** The lifter changed the draft before accepting: "Claude, edited by you". */
  edited_by_user: z.boolean(),
  days: z.array(ProgramDay).min(1).max(7),
});

/** What the next session pre-fills: 190 × 6–8. Unique per program and slot. */
export const NextTarget = z.object({
  ...rowMeta,
  program_id: ProgramID,
  slot_key: SlotKey,
  load_lb: Lb.nullable(),
  reps: Range,
  decision: z.enum(["add_load", "add_reps", "hold", "drop", "deload", "first_time"]),
  /** House voice: "Hit 8, 8, 8. Adding 5 lb." */
  because: z.string().min(1).max(80),
  set_by: Actor,
  from_session_id: SessionID.nullable(),
});

export type ProgressionRule = z.infer<typeof ProgressionRule>;
export type Target = z.infer<typeof Target>;
export type Prescription = z.infer<typeof Prescription>;
export type ProgramDay = z.infer<typeof ProgramDay>;
export type Deload = z.infer<typeof Deload>;
export type ProgramSpec = z.infer<typeof ProgramSpec>;
export type Program = z.infer<typeof Program>;
export type ProgramVersion = z.infer<typeof ProgramVersion>;
export type NextTarget = z.infer<typeof NextTarget>;
