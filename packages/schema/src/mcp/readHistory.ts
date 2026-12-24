// Reads of what already happened: list_changes and list_reports.
import { z } from "zod";
import { ChangeAction, ProposalStatus } from "../audit.ts";
import { ChangeID, ProgramID, ProposalID, ReportID } from "../ids.ts";
import { ReportKind, ReportSections } from "../notes.ts";
import { Instant, LocalDate } from "../primitives.ts";
import { Cursor, DateSpan, readEnvelope } from "./envelope.ts";

export const ListChangesInput = z.strictObject({
  since: LocalDate.optional().describe("First day to list, YYYY-MM-DD. Left out, 30 days ago."),
  author: z
    .enum(["me", "lifter", "all"])
    .default("all")
    .describe("me: this connection's own changes, the ones it may revert. lifter: what they changed themselves."),
  limit: z.number().int().min(1).max(50).default(20).describe("Most changes per page."),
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
  program_id: ProgramID.optional().describe("Only this program's reports."),
  kind: ReportKind.optional().describe("Only weekly recaps (weekly) or program recaps (block)."),
  report_id: ReportID.optional().describe("One report, with its sections."),
  limit: z.number().int().min(1).max(20).default(8).describe("Most reports per page."),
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
