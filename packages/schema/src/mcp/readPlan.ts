// Reads about the lifter and the plan: get_athlete, get_readiness, get_program.
import { z } from "zod";
import { Constraint } from "../athlete.ts";
import { ProposalStatus, Scope } from "../audit.ts";
import { ProgramID, ProposalID } from "../ids.ts";
import { GoalLines } from "../lifterGoal.ts";
import { DayKey, Goal, Instant, Lb, LocalDate, SlotKey, Weekday, WeightUnit } from "../primitives.ts";
import { Prescription, Schedule } from "../program.ts";
import { PhaseName, ProgramPhase } from "../programPhase.ts";
import { Equipment } from "../equipment.ts";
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
  goals: GoalLines,
  gym: z.object({
    name: z.string(),
    bar_lb: Lb,
    plates_lb: z.array(Lb),
    dumbbells: z.object({ min_lb: Lb, max_lb: Lb, step_lb: Lb }),
    machine_step_lb: Lb,
    equipment: z.array(Equipment),
    own_equipment: z
      .array(z.string())
      .describe("Equipment the lifter added in their own words. No catalog exercise names it; add_exercise can."),
    removed_exercises: z
      .number()
      .int()
      .min(0)
      .describe(
        "How many exercises the lifter took out of their gym. search_exercises leaves them out; don't suggest one.",
      ),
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

export const GetProgramInput = z.strictObject({
  program_id: ProgramID.optional().describe(
    "A program id, prg_…, one from past included. Leave out for the active program.",
  ),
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
  /** A lift whose weeks are written out: "week 2: 75%; week 3: 80%, 3 reps". */
  weeks: z.string().optional(),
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

/** A program the lifter ran before and trained on. */
const PastProgram = z.object({
  id: ProgramID,
  name: z.string(),
  started_on: LocalDate,
  ended_on: LocalDate,
  weeks: z.number().int().describe("How long it was written to run; a stopped one ended sooner."),
});

/** One phase of a longer program, itself a program. */
const Phase = z.object({
  id: ProgramID,
  number: z.number().int().min(1),
  name: PhaseName,
  weeks: z.number().int(),
  /** For one to come: the day after the phase before it ends, as things stand. */
  starts_on: LocalDate.nullable(),
  ended_on: LocalDate.nullable(),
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
    /** The last day it ran; null while it runs. */
    ended_on: LocalDate.nullable(),
    deload: z.object({ weeks: z.array(z.number().int()), display: z.string() }).nullable(),
    progression: z.enum(["double", "fixed", "ai"]),
    /** "Set days" or "Any days · 4 a week": on any days, next_session is the first day not done this week. */
    schedule: z.object({ kind: Schedule, display: z.string() }),
    /** "Phase 1 of 3, Build"; null for a program with one. */
    phase: ProgramPhase.pick({ number: true, of: true, name: true }).nullable(),
    /** "Built by ChatGPT". */
    origin: z.string(),
  }),
  position: z
    .object({
      week: z.number().int(),
      of: z.number().int(),
      next_session: z.object({ date: LocalDate, day_key: DayKey, name: z.string() }).nullable(),
      /**
       * Today in the lifter's time zone: done (a finished workout synced),
       * planned (a program day not logged yet) or rest. A workout still in
       * progress syncs when it finishes, so it reads as planned.
       */
      today: z.object({
        date: LocalDate,
        status: z.enum(["done", "planned", "rest"]),
        day_key: DayKey.nullable(),
        display: z.string(),
      }),
      /** What a break does to this program: weeks keep counting, targets hold, long breaks come back lighter. */
      away: z.string(),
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
  phases: z
    .array(Phase)
    .describe(
      "Every phase of the program in order, when it has several; empty for a program with one. Each starts the day after the one before it ends. Read one's days with program_id. propose_program_change edits only the phase that runs now.",
    ),
  past: z
    .array(PastProgram)
    .describe("Programs the lifter ran before, the last to end first. Read one with program_id."),
});
