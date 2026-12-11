// list_reports: earlier progress reports, newest first, so a block review can
// follow up on what the weekly check-ins said. Headlines and next lines only;
// one report by id comes with its sections.
import { and, desc, eq, inArray, isNotNull, isNull, lt, or, sql } from "drizzle-orm";
import type { SQL } from "drizzle-orm";
import { NoteID } from "@topset/schema/ids.ts";
import type { ProposalID } from "@topset/schema/ids.ts";
import type { ListReportsInput, ListReportsOutput } from "@topset/schema/mcp/readHistory.ts";
import type { z } from "zod";
import { notes } from "../db/notes.ts";
import { proposals } from "../db/proposals.ts";
import type { Caller, Deps } from "./caller.ts";
import { decodeCursor, encodeCursor } from "./cursors.ts";
import type { Position } from "./cursors.ts";
import { isFailure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { plural } from "./display.ts";
import { envelope, readContext } from "./readContext.ts";

type Input = z.infer<typeof ListReportsInput>;
type Output = z.input<typeof ListReportsOutput>;
type NoteRow = typeof notes.$inferSelect;

export const NOTE_KIND = { weekly: "check_in", block: "block_review" } as const;

function filters(caller: Caller, input: Input): SQL[] {
  const where: SQL[] = [eq(notes.athleteId, caller.athleteId), isNull(notes.deletedAt), isNotNull(notes.report)];
  if (input.program_id !== undefined) {
    where.push(eq(notes.targetType, "program"), eq(notes.targetId, input.program_id));
  }
  if (input.kind !== undefined) {
    where.push(eq(notes.kind, NOTE_KIND[input.kind]));
  }
  if (input.report_id !== undefined) {
    where.push(sql`${notes.report}->>'id' = ${input.report_id}`);
  }
  return where;
}

function after(position: Position<NoteID> | null): SQL | undefined {
  if (position === null) {
    return undefined;
  }
  const at = new Date(position.at);
  return or(lt(notes.createdAt, at), and(eq(notes.createdAt, at), lt(notes.id, position.id)));
}

async function statuses(deps: Deps, caller: Caller, rows: readonly NoteRow[]) {
  const ids = rows.flatMap((row) => (row.report?.proposal_id ? [row.report.proposal_id] : []));
  if (ids.length === 0) {
    return new Map<ProposalID, (typeof proposals.$inferSelect)["status"]>();
  }
  const found = await deps.db
    .select({ id: proposals.id, status: proposals.status })
    .from(proposals)
    .where(and(eq(proposals.athleteId, caller.athleteId), inArray(proposals.id, ids)));
  return new Map(found.map((row) => [row.id, row.status]));
}

export async function listReports(deps: Deps, caller: Caller, input: Input): Promise<Output | Failure> {
  const position = decodeCursor(input.cursor, NoteID);
  if (isFailure(position)) {
    return position;
  }
  const context = await readContext(deps, caller);
  const rows = await deps.db
    .select()
    .from(notes)
    .where(and(...filters(caller, input), after(position)))
    .orderBy(desc(notes.createdAt), desc(notes.id))
    .limit(input.limit + 1);
  const page = rows.slice(0, input.limit);
  const status = await statuses(deps, caller, page);
  const mine = caller.actor.connection_id;
  const reports = page.flatMap((row) => {
    const report = row.report;
    if (report === null) {
      return [];
    }
    const proposalStatus = report.proposal_id === null ? undefined : status.get(report.proposal_id);
    return [
      {
        id: report.id,
        kind: report.kind,
        author: row.createdBy.name,
        period: report.period,
        headline: report.sections.headline,
        next: report.sections.next,
        proposal:
          report.proposal_id === null || proposalStatus === undefined
            ? null
            : { id: report.proposal_id, status: proposalStatus },
        yours: mine !== null && row.createdBy.connection_id === mine,
        ...(input.report_id === undefined ? {} : { sections: report.sections }),
      },
    ];
  });
  const last = page.at(-1);
  const nextCursor =
    rows.length > input.limit && last !== undefined
      ? encodeCursor({ at: last.createdAt.toISOString(), id: last.id })
      : null;
  const headline =
    reports.length === 0 ? "No saved reports yet." : `${plural(reports.length, "report")}, newest first.`;
  return { ...envelope(context, { headline, nextCursor }), reports };
}
