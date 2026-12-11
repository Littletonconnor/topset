// Reads of what already happened: list_changes and list_reports.
import { z } from "zod";
import { ChangeAction, ProposalStatus } from "../audit.ts";
import { ChangeID, ProgramID, ProposalID, ReportID } from "../ids.ts";
import { ReportKind, ReportSections } from "../notes.ts";
import { Instant, LocalDate } from "../primitives.ts";
import { Cursor, DateSpan, readEnvelope } from "./envelope.ts";

export const ListChangesInput = z.strictObject({
  /** Defaults to 30 days ago. */
  since: LocalDate.optional(),
  /** me: this connection's own changes. */
  author: z.enum(["me", "lifter", "all"]).default("all"),
  limit: z.number().int().min(1).max(50).default(20),
  cursor: Cursor.optional(),
});

export const ListChangesOutput = z.object({
  ...readEnvelope,
  changes: z.array(
    z.object({
      id: ChangeID,
      at: Instant,
      author: z.string(),
      action: ChangeAction,
      /** The proposal's status, for proposal rows. */
      status: ProposalStatus.nullable(),
      summary: z.string(),
      reason: z.string().nullable(),
      decided_by: z.string().nullable(),
      undoable: z.boolean(),
      /** Whether this connection may revert it. */
      yours: z.boolean(),
    }),
  ),
});

export const ListReportsInput = z.strictObject({
  program_id: ProgramID.optional(),
  kind: ReportKind.optional(),
  /** One report, with its sections. */
  report_id: ReportID.optional(),
  limit: z.number().int().min(1).max(20).default(8),
  cursor: Cursor.optional(),
});

export const ListReportsOutput = z.object({
  ...readEnvelope,
  reports: z.array(
    z.object({
      id: ReportID,
      kind: ReportKind,
      author: z.string(),
      period: DateSpan,
      headline: z.string(),
      next: z.string(),
      proposal: z.object({ id: ProposalID, status: ProposalStatus }).nullable(),
      yours: z.boolean(),
      /** Only when asked for by report_id. */
      sections: ReportSections.optional(),
    }),
  ),
});
