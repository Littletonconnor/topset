// add_note: a note the lifter sees in the app. It lands at once, attributed
// to the AI, and can be undone from the change log.
import { NoteID } from "@topset/schema/ids.ts";
import { type AddNoteInput, AddNoteOutput } from "@topset/schema/mcp/write-log.ts";
import type { z } from "zod";
import { notes } from "../db/notes.ts";
import type { Caller, Deps } from "./caller.ts";
import { recordChange } from "./changes.ts";
import { type Failure, failure, isFailure } from "./failures.ts";
import { newId } from "./ids.ts";
import { noteTargetLabel } from "./note-targets.ts";
import { writeMeta } from "./rows.ts";
import { lintFields } from "./voice-lint.ts";
import { guardedWrite } from "./write-guard.ts";

type Input = z.infer<typeof AddNoteInput>;
type Output = z.input<typeof AddNoteOutput>;

export async function addAiNote(deps: Deps, caller: Caller, input: Input): Promise<Output | Failure> {
  if (input.pinned === true && input.target.type !== "exercise") {
    return failure("invalid_input", {
      message: "Only exercise notes can be pinned.",
      fix: "Leave pinned out, or target an exercise.",
    });
  }
  const lint = lintFields({ reason: input.reason, body: input.body });
  if (lint !== null) return lint;
  const label = await noteTargetLabel(deps, caller, input.target);
  if (isFailure(label)) return label;
  const request = { caller, output: AddNoteOutput, tool: "add_note", idempotencyKey: input.idempotency_key, input };
  return guardedWrite(deps, request, async ({ tx, now }): Promise<Output | Failure> => {
    const id = newId("not", NoteID);
    await tx.insert(notes).values({
      id,
      ...writeMeta(caller, now),
      targetType: input.target.type,
      targetId: input.target.id,
      kind: input.kind,
      body: input.body,
      pinned: input.pinned ?? false,
    });
    const changeId = await recordChange(
      { tx, caller, now },
      {
        action: "note.added",
        entity: { type: "note", id },
        summary: `${caller.actor.name} added a note to ${label}`,
        reason: input.reason,
        after: { note_id: id },
        undoable: true,
      },
    );
    return {
      status: "saved",
      change_id: changeId,
      app_link: null,
      message: `Saved on ${label}. It shows in the app now and can be undone from the change log.`,
      warnings: [],
      note: { id, target: label, kind: input.kind, chars: input.body.length },
    };
  });
}
