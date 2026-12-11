// Notes the lifter or an AI writes against a session, exercise, program, day or the athlete.
import { and, desc, eq, isNull } from "drizzle-orm";
import { NoteID } from "@topset/schema/ids.ts";
import type { Note, NoteTarget } from "@topset/schema/notes.ts";
import { notes } from "../db/notes.ts";
import type { Caller, Deps } from "./caller.ts";
import { newId } from "./ids.ts";
import { metaOf, writeMeta } from "./rows.ts";

type NoteRow = typeof notes.$inferSelect;

export interface NewNote {
  readonly target: NoteTarget;
  readonly kind: Note["kind"];
  readonly body: string;
  readonly pinned?: boolean;
}

function toNote(row: NoteRow): Note {
  return {
    id: row.id,
    ...metaOf(row),
    target: { type: row.targetType, id: row.targetId },
    kind: row.kind,
    body: row.body,
    pinned: row.pinned,
    report: row.report,
  };
}

export async function addNote(deps: Deps, caller: Caller, note: NewNote): Promise<Note> {
  const [row] = await deps.db
    .insert(notes)
    .values({
      id: newId("not", NoteID),
      ...writeMeta(caller, new Date()),
      targetType: note.target.type,
      targetId: note.target.id,
      kind: note.kind,
      body: note.body,
      pinned: note.pinned ?? false,
    })
    .returning();
  if (row === undefined) {
    throw new Error("Inserting a note returned no row");
  }
  return toNote(row);
}

/** The caller's notes on one target, newest first. */
export async function listNotes(deps: Deps, caller: Caller, target: NoteTarget): Promise<Note[]> {
  const rows = await deps.db
    .select()
    .from(notes)
    .where(
      and(
        eq(notes.athleteId, caller.athleteId),
        eq(notes.targetType, target.type),
        eq(notes.targetId, target.id),
        isNull(notes.deletedAt),
      ),
    )
    .orderBy(desc(notes.createdAt));
  return rows.map(toNote);
}
