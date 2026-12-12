// Direct writes: log_session, add_note, save_report, revert_change. Each lands
// at once, attributed to the AI, and can be undone.
import { z } from "zod";
import { ChangeID, ExerciseID, NoteID, ProposalID, ReportID, SessionID } from "../ids.ts";
import { SetType } from "../log.ts";
import { NoteKind, NoteTarget, ReportFigures, ReportKind, ReportLift } from "../notes.ts";
import { DayKey, Lb, LocalDate, NoteBody, Rpe } from "../primitives.ts";
import { Period, PrKind, writeInput, writeResult } from "./envelope.ts";

/** Fields are checked against the exercise's tracking type. */
export const LogSetInput = z.object({
  load_lb: Lb.optional(),
  reps: z.number().int().min(0).max(100).optional(),
  rpe: Rpe.optional(),
  type: SetType.default("working"),
  duration_s: z.number().int().min(1).optional(),
  distance_m: z.number().min(0).optional(),
});

/** A workout done away from the app. */
export const LogSessionInput = z.object({
  /** Today or earlier, within a year. */
  date: LocalDate,
  name: z.string().min(1).max(40).default("Workout"),
  /** Counts it as that planned day, if that day is planned on date. */
  day_key: DayKey.optional(),
  duration_min: z.number().int().min(1).max(600).optional(),
  exercises: z
    .array(z.object({ exercise_id: ExerciseID, sets: z.array(LogSetInput).min(1).max(30) }))
    .min(1)
    .max(30),
  note: NoteBody.optional(),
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
  target: NoteTarget,
  /** block_review notes come only from save_report. */
  kind: NoteKind.exclude(["block_review"]),
  body: NoteBody,
  /** Exercise targets only. */
  pinned: z.boolean().optional(),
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
    kind: ReportKind,
    /** A finished week or block. */
    period: Period,
    headline: z.string().min(1).max(140),
    /** 1–3 for a weekly report, up to 6 for a block. Each must be trained in the period. */
    lifts: z.array(ReportLift).min(1).max(6),
    volume: z.string().max(280).optional(),
    /** Ignored without health:read. */
    recovery: z.string().max(280).optional(),
    /** Block reports only. */
    carry_forward: z.array(z.string().min(1).max(140)).max(3).optional(),
    next: z.string().min(1).max(280),
    /** This connection's pending proposal to attach. */
    proposal_id: ProposalID.optional(),
    ...writeInput,
  })
  .refine((input) => input.kind === "block" || input.lifts.length <= 3, {
    message: "A weekly report takes 1–3 lifts",
    path: ["lifts"],
  })
  .refine((input) => input.kind === "block" || input.carry_forward === undefined, {
    message: "carry_forward is for block reports only",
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
  /** null when the lifter turned off Save check-ins (status "shown"). */
  note_id: NoteID.nullable(),
  /** The weekly check-in on the lifter's Home was updated: needs home:write and a series the lifter kept. */
  home_updated: z.boolean().default(false),
});

export const RevertChangeInput = z.object({ change_id: ChangeID, ...writeInput });

export const RevertChangeOutput = z.object({
  ...writeResult,
  result: z.object({ version: z.number().int().nullable(), display: z.string() }),
});
