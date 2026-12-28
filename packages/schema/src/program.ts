// The plan: rules, prescriptions, days, and the frozen versions they live in.
import { z } from "zod";
import { rowMeta } from "./attribution.ts";
import { ExerciseID, ProgramID, ProposalID, VersionID } from "./ids.ts";
import { DayKey, Goal, Lb, LocalDate, Range, Reason, SlotKey, Weekday } from "./primitives.ts";
import { ProgramFocus } from "./programFocus.ts";
import { MAX_PHASES, PhaseName, ProgramPhase } from "./programPhase.ts";
import { ProgramResumes } from "./programResume.ts";
import { SetScheme, setStyleDefaults, setStyleFields } from "./setStyle.ts";
import { Target } from "./target.ts";
import { ByWeek } from "./weekDose.ts";

export const ProgressionDouble = z.object({
  kind: z.literal("double"),
  /** Bottom of the range missed this many times at one load → miss_action. */
  miss_limit: z.number().int().min(1).max(4).default(2),
  miss_action: z.enum(["hold", "drop_5", "drop_10"]).default("hold"),
});
/** Only the lifter or an accepted Proposal changes loads. */
export const ProgressionFixed = z.object({ kind: z.literal("fixed") });
/** No automatic change; the AI proposes loads weekly, and the fallback runs after 10 quiet days. */
export const ProgressionAi = z.object({
  kind: z.literal("ai"),
  fallback: z.enum(["double", "fixed"]).default("double"),
});
export const ProgressionRule = z.discriminatedUnion("kind", [ProgressionDouble, ProgressionFixed, ProgressionAi]);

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
  /** How each set is done: straight, top_backoff, rest_pause, myo_reps or drop. */
  scheme: SetScheme,
  backoff_pct: z.number().int().min(5).max(30).nullable(),
  ...setStyleFields,
  /** null = the Settings default for the exercise's mechanic. */
  rest_s: z.number().int().min(15).max(600).nullable(),
  /** null = the Gym step for the loading type. */
  step_lb: Lb.nullable(),
  /** Overrides the program's rule for this slot only. */
  progression: ProgressionRule.nullable(),
  warmups: z.enum(["auto", "none", "custom"]),
  note: z.string().max(140).nullable(),
  by_week: ByWeek,
});

const fields = PrescriptionFields.shape;

/** One exercise's plan inside a day. Displays as 3 × 6–8 @ 8 · 185 lb · 2:30. */
export const Prescription = PrescriptionFields.extend({
  superset: fields.superset.default(null),
  amrap_last: fields.amrap_last.default(false),
  rpe: fields.rpe.default(null),
  scheme: fields.scheme.default("straight"),
  backoff_pct: fields.backoff_pct.default(null),
  ...setStyleDefaults,
  rest_s: fields.rest_s.default(null),
  step_lb: fields.step_lb.default(null),
  progression: fields.progression.default(null),
  warmups: fields.warmups.default("auto"),
  note: fields.note.default(null),
  by_week: fields.by_week.default(null),
});

/** set_days: each day on its weekday. any_days: in order on whichever days the lifter trains; the week is done once every day is. */
export const Schedule = z.enum(["set_days", "any_days"]);

/** "Push A" on Wednesday. Array order is the order in the week (from the program's first day) and in the day. */
export const ProgramDay = z.object({
  day_key: DayKey,
  name: z.string().min(1).max(24),
  /** null = any day, done in order. Always null when the program runs on any days. */
  weekday: Weekday.nullable(),
  prescriptions: z.array(Prescription).min(1).max(15),
});

export const Deload = z.object({
  weeks: z.array(z.number().int().min(1)).min(1),
  sets_delta: z.number().int().min(-3).max(0).default(-1),
  load_pct: z.number().int().min(-30).max(0).default(-10),
});

/** As sent by a person or an AI: the server assigns slot_key from the day. */
export const PrescriptionSpec = Prescription.partial({ slot_key: true });

/** A day as sent: the server fills day_key from the name. */
export const ProgramDaySpec = ProgramDay.extend({ prescriptions: z.array(PrescriptionSpec).min(1).max(15) }).partial({
  day_key: true,
});

/** How a program, or one phase of it, runs from its first week to its last. */
const plan = {
  weeks: z.number().int().min(1).max(26),
  deload: Deload.nullable().default(null),
  ramp: z
    .boolean()
    .default(false)
    .describe(
      "Ramp the weeks: each slot's RPE climbs about a point by the end of every run of weeks between deloads, and a muscle gains a set a week while every exercise for it meets its target, up to 20 a week. Write week 1; Topset works out the rest.",
    ),
  schedule: Schedule.default("set_days").describe(
    "set_days: each day has its weekday. any_days: no weekdays; the lifter trains the days in order on any days, as many a week as there are days, and the week is done once each is. Use any_days when the lifter says their days vary; leave weekday null on every day.",
  ),
  progression: ProgressionRule.default({ kind: "double", miss_limit: 2, miss_action: "hold" }),
  focus: ProgramFocus,
  days: z.array(ProgramDaySpec).min(1).max(7),
};

/** A phase after the first, with its own weeks and days. It has no date: it starts the day after the one before it ends. */
export const PhaseSpec = z.object({ name: PhaseName, ...plan });

/** What a person or an AI sends to create a program. */
export const ProgramSpec = z.object({
  name: z.string().min(1).max(60),
  goal: Goal,
  start_on: LocalDate.optional().describe(
    "First day of week 1, YYYY-MM-DD: any day from today on, today included. Each week runs 7 days from it, so a Sunday start runs Sunday to Saturday; put day 1 of the split on that weekday. Left out, the program starts next Monday.",
  ),
  ...plan,
  phase_name: PhaseName.optional().describe(
    'What the first phase is for, such as "Build", when later_phases has any. weeks and days above are the first phase\'s.',
  ),
  later_phases: z
    .array(PhaseSpec)
    .max(MAX_PHASES - 1)
    .optional()
    .describe(
      "The phases after the first, in order, for a program whose lifts, days or sets change part of the way. The lifter accepts once, and each phase starts the day after the one before it ends. Leave out when one week of days runs throughout; write weeks that only change sets, reps or percents in by_week.",
    ),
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
  /** Each time it picked up again after a stop, oldest first. Empty for a program that ran straight through. */
  resumes: ProgramResumes,
  /** Which phase of a longer program this is; null for a program with one. */
  phase: ProgramPhase.nullable(),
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
  /** Set weekdays, or the days in order on any days of the week. */
  schedule: Schedule.default("set_days"),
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

export type ProgressionRule = z.infer<typeof ProgressionRule>;
export type Prescription = z.infer<typeof Prescription>;
export type ProgramDay = z.infer<typeof ProgramDay>;
export type Deload = z.infer<typeof Deload>;
export type Schedule = z.infer<typeof Schedule>;
export type PhaseSpec = z.infer<typeof PhaseSpec>;
export type ProgramSpec = z.infer<typeof ProgramSpec>;
export type Program = z.infer<typeof Program>;
export type ProgramVersion = z.infer<typeof ProgramVersion>;
