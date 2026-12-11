// The phone's change-log lines about a program, stored under the phone's ids
// so Undo on either side names the same change. Each is stored once: a resent
// upload changes nothing.
import { and, eq, isNull, sql } from "drizzle-orm";
import type { ProgramID } from "@topset/schema/ids.ts";
import type { ProgramChangeRecord } from "@topset/schema/programSync.ts";
import { changeEvents } from "../db/changes.ts";
import { writeMeta } from "./rows.ts";
import type { Write } from "./writes.ts";

const versionField = (id: string | null) => (id === null ? null : { version_id: id });

const UNDOABLE = new Set<ProgramChangeRecord["action"]>(["program.created", "version.created", "override.added"]);

/** One line as a change event, shaped like the ones the server writes itself. */
function changeColumns(write: Write, programId: ProgramID, record: ProgramChangeRecord) {
  const { caller, now } = write;
  return {
    id: record.id,
    ...writeMeta(caller, now),
    at: new Date(record.at),
    actor: caller.actor,
    connectionId: caller.actor.connection_id,
    action: record.action,
    entityType: record.override_id === null ? "program" : "session_override",
    entityId: record.override_id ?? programId,
    summary: record.summary,
    reason: null,
    before: versionField(record.before_version_id),
    after: record.override_id === null ? versionField(record.after_version_id) : { override_id: record.override_id },
    undoable: UNDOABLE.has(record.action),
    revertOf: record.revert_of,
  };
}

/** Logs each line once; an undo marks the change it undid, as the server's own undo does. */
export async function writeUploadedChanges(
  write: Write,
  programId: ProgramID,
  records: readonly ProgramChangeRecord[],
): Promise<void> {
  if (records.length === 0) {
    return;
  }
  const { tx, caller, now } = write;
  const inserted = await tx
    .insert(changeEvents)
    .values(records.map((record) => changeColumns(write, programId, record)))
    .onConflictDoNothing()
    .returning({ id: changeEvents.id, revertOf: changeEvents.revertOf });
  const undos = inserted.flatMap(({ id, revertOf }) => (revertOf === null ? [] : [{ id, revertOf }]));
  await Promise.all(
    undos.map(({ id, revertOf }) =>
      tx
        .update(changeEvents)
        .set({ revertedBy: id, updatedAt: now, rev: sql`${changeEvents.rev} + 1` })
        .where(
          and(
            eq(changeEvents.athleteId, caller.athleteId),
            eq(changeEvents.id, revertOf),
            isNull(changeEvents.revertedBy),
          ),
        ),
    ),
  );
}
