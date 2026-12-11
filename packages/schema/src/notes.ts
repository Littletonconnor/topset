// Notes, the lifter's or an AI's, and the progress reports save_report keeps on them.
import { z } from "zod";
import { rowMeta } from "./attribution.ts";
import { ExerciseID, NoteID, ProposalID, ReportID } from "./ids.ts";
import { Instant, LocalDate, NoteBody } from "./primitives.ts";

export const NoteTargetType = z.enum(["session", "exercise", "program", "day", "athlete"]);

/** id is an entity id, or a day_key for a day. */
export const NoteTarget = z.object({ type: NoteTargetType, id: z.string().min(1).max(64) });

/** check_in holds weekly reports; block_review holds block reports. */
export const NoteKind = z.enum(["note", "check_in", "debrief", "block_review"]);

export const ReportKind = z.enum(["weekly", "block"]);

/** A calendar week or a block, in local dates. */
export const ReportPeriod = z.object({ from: LocalDate, to: LocalDate, label: z.string().min(1).max(40) });

export const ReportLift = z.object({ exercise_id: ExerciseID, comment: z.string().min(1).max(140) });

/** The AI's words, in the order the report draws them. */
export const ReportSections = z.object({
  headline: z.string().min(1).max(140),
  lifts: z.array(ReportLift).min(1).max(6),
  volume: z.string().max(280).nullable(),
  recovery: z.string().max(280).nullable(),
  /** Block reports only. */
  carry_forward: z.array(z.string().min(1).max(140)).max(3),
  next: z.string().min(1).max(280),
});

/**
 * Topset's figures for the period, frozen when the report was saved and never
 * recomputed, so the report reads the same later. Their shape belongs to the
 * report template, so the contract only promises a JSON object.
 */
export const ReportFigures = z.record(z.string(), z.unknown());

export const Report = z.object({
  id: ReportID,
  kind: ReportKind,
  period: ReportPeriod,
  sections: ReportSections,
  figures: ReportFigures,
  /** Its card shows that proposal's current status. */
  proposal_id: ProposalID.nullable(),
});

/** Unique per author connection, target program, kind and period when it carries a report. */
export const Note = z.object({
  id: NoteID,
  ...rowMeta,
  target: NoteTarget,
  kind: NoteKind,
  /** Plain text. Linted for kg and hype words when an AI writes it. */
  body: NoteBody,
  /** Pinned exercise notes show while logging. */
  pinned: z.boolean(),
  /** Present on check_in and block_review notes from save_report. */
  report: Report.nullable(),
});

/**
 * A report as the phone stores it: the report, under the id of the note that
 * holds it, with who wrote it and when. GET /v1/reports sends these.
 */
export const SavedReport = Report.omit({ id: true }).extend({
  id: NoteID,
  report_id: ReportID,
  /** "Claude". */
  author: z.string().min(1).max(40),
  created_at: Instant,
});

/** GET /v1/reports: reports saved after `since`, when given. */
export const SavedReportQuery = z.object({ since: Instant.optional() });

export type NoteTarget = z.infer<typeof NoteTarget>;
export type NoteKind = z.infer<typeof NoteKind>;
export type Report = z.infer<typeof Report>;
export type Note = z.infer<typeof Note>;
export type SavedReport = z.infer<typeof SavedReport>;
