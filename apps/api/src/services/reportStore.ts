// Saving a report: one Note on the program (check_in for a week, block_review
// for a block) carrying the AI's sections and the frozen figures. Saving again
// for the same period replaces this connection's earlier report; the earlier
// one stays in the change log.
import { and, eq, isNull, sql } from "drizzle-orm";
import { NoteID, ReportID } from "@topset/schema/ids.ts";
import type { SaveReportInput, SaveReportOutput } from "@topset/schema/mcp/writeLog.ts";
import type { Report } from "@topset/schema/notes.ts";
import type { z } from "zod";
import { notes } from "../db/notes.ts";
import { hasScope } from "./caller.ts";
import type { Caller } from "./caller.ts";
import { exerciseById } from "./catalog.ts";
import { recordChange } from "./changes.ts";
import type { Write } from "./writes.ts";
import { newId } from "./ids.ts";
import { blockWeek } from "@topset/training/periods.ts";
import { blockOf } from "./periods.ts";
import type { ActiveProgram } from "./programs.ts";
import { openLink } from "./openLink.ts";
import { NOTE_KIND } from "./reportList.ts";
import { writeMeta } from "./rows.ts";

type Input = z.infer<typeof SaveReportInput>;
type Output = z.input<typeof SaveReportOutput>;

/** A name to open a sentence with: "the lifter" becomes "The lifter". */
const opening = (name: string): string => `${name.charAt(0).toUpperCase()}${name.slice(1)}`;

export interface ReportToStore {
  readonly input: Input;
  readonly span: { readonly label: string; readonly from: string; readonly to: string };
  readonly figures: Record<string, unknown>;
  readonly program: ActiveProgram | null;
  readonly athleteName: string;
}

export const reportLink = (id: ReportID): string => openLink("reports", id);

function titleOf(report: ReportToStore): string {
  const { program, span, input } = report;
  if (input.kind === "block") {
    return program === null ? `Block review · ${span.label}` : `${program.program.name} · block review`;
  }
  const week = blockWeek(blockOf(program), span.from);
  return week === null || program === null ? span.label : `Week ${week} of ${program.version.weeks}`;
}

function sectionsOf(caller: Caller, input: Input): Report["sections"] {
  return {
    headline: input.headline,
    lifts: input.lifts,
    volume: input.volume ?? null,
    // Recovery words need health:read, like the figures they talk about.
    recovery: hasScope(caller, "health:read") ? (input.recovery ?? null) : null,
    carry_forward: input.carry_forward ?? [],
    next: input.next,
  };
}

/** The plain-text copy for search, export and text-only clients. */
function bodyOf(title: string, sections: Report["sections"]): string {
  const lifts = sections.lifts.map(
    (lift) => `${exerciseById(lift.exercise_id)?.name ?? lift.exercise_id}: ${lift.comment}`,
  );
  const lines = [
    title,
    sections.headline,
    ...lifts,
    sections.volume,
    sections.recovery,
    ...sections.carry_forward.map((line) => `Carry forward: ${line}`),
    `Next: ${sections.next}`,
  ];
  return lines
    .filter((line): line is string => line !== null && line !== "")
    .join("\n")
    .slice(0, 1000);
}

/** Soft-deletes this connection's earlier report on the same target, kind and period. */
type NoteRow = typeof notes.$inferSelect;

interface ReportNote {
  readonly targetType: NoteRow["targetType"];
  readonly targetId: string;
  readonly kind: NoteRow["kind"];
  readonly span: ReportToStore["span"];
}

async function replaceEarlier({ tx, caller, now }: Write, note: ReportNote) {
  await tx
    .update(notes)
    .set({ deletedAt: now, updatedAt: now, updatedBy: caller.actor, rev: sql`${notes.rev} + 1` })
    .where(
      and(
        eq(notes.athleteId, caller.athleteId),
        eq(notes.targetType, note.targetType),
        eq(notes.targetId, note.targetId),
        eq(notes.kind, note.kind),
        isNull(notes.deletedAt),
        sql`${notes.createdBy}->>'connection_id' = ${caller.actor.connection_id}`,
        sql`${notes.report}->'period'->>'from' = ${note.span.from}`,
        sql`${notes.report}->'period'->>'to' = ${note.span.to}`,
      ),
    );
}

/** With Save check-ins off, the report goes back for the chat and nothing is stored. */
function shownOnly(caller: Caller, report: ReportToStore, summary: Output["report"]): Output {
  return {
    status: "shown",
    change_id: null,
    app_link: null,
    message: `Not saved: Save check-ins is off for ${caller.actor.name}. Show the report in the chat.`,
    warnings: [],
    report: summary,
    figures: report.figures,
    note_id: null,
  };
}

export async function storeReport(write: Write, report: ReportToStore): Promise<Output> {
  const { tx, caller, now } = write;
  const { input, span } = report;
  const id = newId("rpt", ReportID);
  const title = titleOf(report);
  const sections = sectionsOf(caller, input);
  const summary = { id, kind: input.kind, title, period: { from: span.from, to: span.to } };
  if (caller.connection?.saveReports === false) {
    return shownOnly(caller, report, summary);
  }
  const target: Pick<ReportNote, "targetType" | "targetId"> =
    report.program === null
      ? { targetType: "athlete", targetId: caller.athleteId }
      : { targetType: "program", targetId: report.program.program.id };
  const kind = NOTE_KIND[input.kind];
  await replaceEarlier(write, { ...target, kind, span });
  const noteId = newId("not", NoteID);
  const stored: Report = {
    id,
    kind: input.kind,
    period: { from: span.from, to: span.to, label: title },
    sections,
    figures: report.figures,
    proposal_id: input.proposal_id ?? null,
  };
  await tx.insert(notes).values({
    id: noteId,
    ...writeMeta(caller, now),
    ...target,
    kind,
    body: bodyOf(title, sections),
    pinned: false,
    report: stored,
  });
  const changeId = await recordChange(
    { tx, caller, now },
    {
      action: "report.saved",
      entity: { type: "note", id: noteId },
      summary: `${caller.actor.name} saved ${title}`,
      reason: input.reason,
      after: { note_id: noteId, report_id: id },
      undoable: true,
    },
  );
  return {
    status: "saved",
    change_id: changeId,
    app_link: reportLink(id),
    message: `Saved to Topset. ${opening(report.athleteName)} sees it on Home.`,
    warnings: [],
    report: summary,
    figures: report.figures,
    note_id: noteId,
  };
}
