// The AI's saved check-ins and block reviews, whole, for the phone: Home shows
// the newest as a card and Program › Reports keeps them all. Only notes that
// carry a report, and only the caller's.
import { and, asc, eq, gt, isNotNull, isNull } from "drizzle-orm";
import type { SavedReport } from "@topset/schema/notes.ts";
import { notes } from "../db/notes.ts";
import type { Caller, Deps } from "./caller.ts";

/** The caller's reports saved after `since` (all of them without it), oldest first. */
export async function savedReports(deps: Deps, caller: Caller, since: Date | null): Promise<SavedReport[]> {
  const rows = await deps.db
    .select()
    .from(notes)
    .where(
      and(
        eq(notes.athleteId, caller.athleteId),
        isNull(notes.deletedAt),
        isNotNull(notes.report),
        since === null ? undefined : gt(notes.createdAt, since),
      ),
    )
    .orderBy(asc(notes.createdAt), asc(notes.id));
  return rows.flatMap((row) => {
    if (row.report === null) {
      return [];
    }
    const { id: reportId, ...report } = row.report;
    return [
      {
        ...report,
        id: row.id,
        report_id: reportId,
        author: row.createdBy.name,
        created_at: row.createdAt.toISOString(),
      },
    ];
  });
}
