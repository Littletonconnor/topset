// Direct writes: log_session, add_note, save_report, revert_change. Each lands
// at once, attributed to the AI, and can be undone.
import { z } from "zod";
import { ChangeID, ExerciseID, NoteID, ProposalID, ReportID, SessionID } from "../ids.ts";
import { CardioEffort, SetType } from "../log.ts";
import { NoteKind, NoteTarget, ReportFigures, ReportKind, ReportLift } from "../notes.ts";
import { DayKey, Lb, LocalDate, NoteBody, Rpe } from "../primitives.ts";
import { Period, PrKind, writeInput, writeResult } from "./envelope.ts";

/** Fields are checked against the exercise's tracking type. */
export const LogSetInput = z.object({
  load_lb: Lb.optional().describe(
    "Pounds, whatever unit the lifter reads; convert their number first. Left out for a bodyweight set.",
  ),
  reps: z.number().int().min(0).max(100).optional(),
  rpe: Rpe.optional().describe("Only when the lifter said it; never guess."),
  type: SetType.default("working"),
  duration_s: z.number().int().min(1).optional(),
  distance_m: z.number().min(0).optional(),
});

/** What the lifter read off their watch or the machine after a ride, run, class or swim. */
export const LogCardioInput = z
  .object({
    avg_bpm: z.number().int().min(30).max(250).optional(),
    max_bpm: z.number().int().min(30).max(250).optional(),
    effort: CardioEffort.optional().describe("How hard the lifter said it felt; never guess."),
  })
  .refine((cardio) => (cardio.avg_bpm ?? 0) <= (cardio.max_bpm ?? 250), {
    message: "avg_bpm can't be above max_bpm",
    path: ["avg_bpm"],
  });

/** A workout done away from the app. */
export const LogSessionInput = z.object({
  date: LocalDate.describe("The day it was done: today or earlier, within a year, in the lifter's time zone."),
  name: z.string().min(1).max(40).default("Workout").describe('What the lifter calls it, such as "Hotel upper".'),
  day_key: DayKey.optional().describe(
    "The program day it stands in for, from get_program, so it counts toward the plan. Only when that day is planned on date.",
  ),
  duration_min: z.number().int().min(1).max(600).optional().describe("Only when the lifter said how long it took."),
  exercises: z
    .array(
      z.object({
        exercise_id: ExerciseID,
        sets: z.array(LogSetInput).min(1).max(30),
        cardio: LogCardioInput.optional().describe(
          "Runs, rides, classes, swims and cardio machines only: heart rate and effort, when the lifter gave them.",
        ),
      }),
    )
    .min(1)
    .max(30)
    .describe("Each exercise in the order done, with its sets. Ids come from search_exercises."),
  note: NoteBody.optional().describe("Anything the lifter said about the session, in their words."),
  ...writeInput,
});

export const LogSessionOutput = z.object({
  ...writeResult,
  session: z.object({
    id: SessionID,
    display: z.string(),
    lines: z.array(z.string()),
    counts_toward_program: z.boolean(),
    prs: z.array(PrKind),
  }),
});

export const AddNoteInput = z.object({
  target: NoteTarget.describe(
    "What the note sits on: an exercise id, a session id from get_sessions, a program id, a day_key, or the athlete id.",
  ),
  kind: NoteKind.exclude(["block_review"]).describe(
    "note for anything the lifter tells you; debrief after a session; check_in for a weekly recap you don't save as a report.",
  ),
  body: NoteBody.describe("The note, in the lifter's words where you have them."),
  pinned: z
    .boolean()
    .optional()
    .describe("Exercise targets only: shows the note under the lift every time it comes up, such as a seat setting."),
  ...writeInput,
});

export const AddNoteOutput = z.object({
  ...writeResult,
  note: z.object({ id: NoteID, target: z.string(), kind: NoteKind, chars: z.number().int() }),
});

/**
 * The AI sends words and lift ids, never chart numbers: the server works out
 * the figures for the period and checks every number the words quote.
 */
export const SaveReportInput = z
  .object({
    kind: ReportKind.describe("weekly for a finished week, block for a finished program."),
    period: Period,
    headline: z.string().min(1).max(140).describe("One sentence, number first."),
    lifts: z
      .array(ReportLift)
      .min(1)
      .max(6)
      .describe(
        "1–3 lifts for a weekly report, up to 6 for a program, each trained in the period, with one comment each.",
      ),
    volume: z
      .string()
      .max(280)
      .optional()
      .describe("Hard sets per muscle against their targets, in a sentence or two."),
    recovery: z
      .string()
      .max(280)
      .optional()
      .describe("Sleep and readiness in the period. Ignored without health:read."),
    carry_forward: z
      .array(z.string().min(1).max(140))
      .max(3)
      .optional()
      .describe("Program recaps (block) only: up to 3 things to keep doing next."),
    next: z.string().min(1).max(280).describe("What happens next, in plain words. Every report ends with it."),
    proposal_id: ProposalID.optional().describe("Your pending proposal that acts on this report, to show beside it."),
    ...writeInput,
  })
  .refine((input) => input.kind === "block" || input.lifts.length <= 3, {
    message: "A weekly report takes 1–3 lifts",
    path: ["lifts"],
  })
  .refine((input) => input.kind === "block" || input.carry_forward === undefined, {
    message: "carry_forward is for program recaps (block) only",
    path: ["carry_forward"],
  });

export const SaveReportOutput = z.object({
  ...writeResult,
  report: z.object({
    id: ReportID,
    kind: ReportKind,
    title: z.string(),
    period: z.object({ from: LocalDate, to: LocalDate }),
  }),
  figures: ReportFigures,
  /** null when the lifter turned off Save recaps (status "shown"). */
  note_id: NoteID.nullable(),
  /** The weekly check-in on the lifter's Home was updated: needs home:write and a series the lifter kept. */
  home_updated: z.boolean().default(false),
});

export const RevertChangeInput = z.object({
  change_id: ChangeID.describe(
    "The change to undo: one of yours (yours: true) from list_changes, or a write's change_id.",
  ),
  ...writeInput,
});

export const RevertChangeOutput = z.object({
  ...writeResult,
  result: z.object({ version: z.number().int().nullable(), display: z.string() }),
});
