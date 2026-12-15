// Reads about the lifter and the plan: get_athlete, get_readiness,
// get_program, search_exercises.
import { z } from "zod";
import { Constraint } from "../athlete.ts";
import { ProposalStatus, Scope } from "../audit.ts";
import { ExerciseID, ProgramID, ProposalID } from "../ids.ts";
import { ReadinessBand } from "../log.ts";
import { MetricType } from "../body.ts";
import { DayKey, Goal, Instant, Lb, LocalDate, SlotKey, Weekday, WeightUnit } from "../primitives.ts";
import { Prescription, Schedule } from "../program.ts";
import { Equipment, MovementPattern, Muscle, Tracking } from "../vocab.ts";
import { ExerciseRef, readEnvelope } from "./envelope.ts";

export const GetAthleteInput = z.strictObject({});

export const GetAthleteOutput = z.object({
  ...readEnvelope,
  athlete: z.object({
    name: z.string(),
    experience: z.enum(["new", "intermediate", "advanced"]),
    goal: Goal,
    goal_note: z.string().nullable(),
    schedule: z.object({ days: z.array(Weekday), session_minutes: z.number().int() }),
    constraints: z.array(Constraint),
    exercise_notes: z
      .array(z.object({ exercise_id: z.string(), name: z.string(), note: z.string() }))
      .describe("Notes the lifter pinned to exercises: machine settings and cues. Keep them in mind when programming."),
    bodyweight_lb: Lb.nullable(),
    bodyweight_display: z.string().nullable(),
    units: WeightUnit.describe(
      "The unit the lifter reads loads in. Write loads in your words and reasons in it; every `_lb` field stays pounds.",
    ),
  }),
  gym: z.object({
    name: z.string(),
    bar_lb: Lb,
    plates_lb: z.array(Lb),
    dumbbells: z.object({ min_lb: Lb, max_lb: Lb, step_lb: Lb }),
    machine_step_lb: Lb,
    equipment: z.array(Equipment),
  }),
  training_settings: z.object({
    progression: z.enum(["double", "fixed", "ai"]),
    rpe_prompt: z.enum(["never", "working", "every"]),
  }),
  connection: z.object({
    name: z.string(),
    auto_accept: z.enum(["off", "session_adjustments"]),
    scopes: z.array(Scope),
  }),
});

export const GetReadinessInput = z.strictObject({
  days: z.number().int().min(1).max(30).default(7).describe("How many days of history, today included."),
});

export const GetReadinessOutput = z.object({
  ...readEnvelope,
  today: z
    .object({
      date: LocalDate,
      band: ReadinessBand,
      score: z.number().int().nullable(),
      inputs: z.array(
        z.object({
          metric: MetricType,
          value: z.number(),
          baseline: z.number(),
          delta_pct: z.number(),
          effect: z.enum(["up", "neutral", "down"]),
          display: z.string(),
        }),
      ),
      /** "Apple Health". */
      source: z.string().nullable(),
    })
    .nullable(),
  days: z.array(z.object({ date: LocalDate, band: ReadinessBand, score: z.number().int().nullable() })),
  baseline_days: z.number().int().min(0).max(30),
});

export const GetProgramInput = z.strictObject({
  program_id: ProgramID.optional().describe("A program id, prg_…. Leave out for the active program."),
  detail: z
    .enum(["outline", "full"])
    .default("outline")
    .describe('"outline": one line per slot. "full": also every prescription field, for writing changes.'),
});

const Slot = z.object({
  slot_key: SlotKey,
  exercise: ExerciseRef,
  /** "3 × 6–8 @ 8 · 2:30". */
  prescription: z.string(),
  next: z.object({ display: z.string(), because: z.string().nullable() }).nullable(),
  /** detail "full" only. */
  full: Prescription.optional(),
});

/** One program day changed for one dated week: a rest day, a moved day or a one-off tweak. */
export const AdjustedDay = z.object({
  week: z.number().int(),
  day_key: DayKey,
  name: z.string(),
  /** The date the program planned it on. */
  planned_on: LocalDate,
  /** Where it runs instead: null on a rest day; planned_on when it didn't move. */
  runs_on: LocalDate.nullable(),
  /** "Rest day", "Every exercise: load −10%; Every exercise: 1 set fewer". */
  display: z.string(),
  /** The lifter's words, as the AI sent them; null for the lifter's own "This week only". */
  reason: z.string().nullable(),
  /** "You", "Claude". */
  by: z.string(),
});

export const GetProgramOutput = z.object({
  ...readEnvelope,
  program: z.object({
    id: ProgramID,
    name: z.string(),
    goal: Goal,
    status: z.enum(["draft", "active", "inactive", "ended"]),
    version: z.number().int().min(1),
    weeks: z.number().int(),
    started_on: LocalDate.nullable(),
    deload: z.object({ weeks: z.array(z.number().int()), display: z.string() }).nullable(),
    progression: z.enum(["double", "fixed", "ai"]),
    /** "Set days" or "Any days · 4 a week": on any days, next_session is the first day not done this week. */
    schedule: z.object({ kind: Schedule, display: z.string() }),
    /** "Built by ChatGPT". */
    origin: z.string(),
  }),
  position: z
    .object({
      week: z.number().int(),
      of: z.number().int(),
      next_session: z.object({ date: LocalDate, day_key: DayKey, name: z.string() }).nullable(),
    })
    .nullable(),
  adherence: z.object({ block: z.string(), sessions: z.string() }),
  days: z.array(z.object({ day_key: DayKey, name: z.string(), weekday: Weekday.nullable(), slots: z.array(Slot) })),
  /** Dated changes from this week on: rest days, moved days and one-off tweaks. The days above stay as planned. */
  adjusted: z.array(AdjustedDay),
  proposals: z.object({
    pending: z.array(
      z.object({
        id: ProposalID,
        title: z.string(),
        author: z.string(),
        base_version: z.number().int().nullable(),
        created: Instant,
      }),
    ),
    recent: z.array(
      z.object({
        id: ProposalID,
        title: z.string(),
        author: z.string(),
        status: ProposalStatus,
        decided: LocalDate.nullable(),
        result_version: z.number().int().nullable(),
      }),
    ),
  }),
});

export const SearchExercisesInput = z.strictObject({
  query: z
    .string()
    .min(1)
    .max(80)
    .optional()
    .describe(
      'A name or alias, such as "incline press", "ohp" or "rdl", or another app\'s name, such as "Skullcrusher (EZ Bar)".',
    ),
  movement_pattern: MovementPattern.optional().describe("Only this movement pattern."),
  muscle: Muscle.optional().describe("Only exercises that work this muscle, primary or secondary."),
  equipment: Equipment.optional().describe("Only exercises that use this equipment."),
  available_only: z.boolean().default(true).describe("Only exercises the lifter's default gym has the equipment for."),
  limit: z.number().int().min(1).max(25).default(10).describe("Most results to return."),
});

export const SearchExercisesOutput = z.object({
  ...readEnvelope,
  results: z.array(
    z.object({
      id: ExerciseID,
      name: z.string(),
      pattern: MovementPattern,
      primary: z.array(Muscle),
      equipment: z.array(Equipment),
      tracking: Tracking,
      last_done: z.object({ date: LocalDate, display: z.string() }).nullable(),
      e1rm_lb: z.number().nullable(),
    }),
  ),
  more: z.number().int().min(0),
});
