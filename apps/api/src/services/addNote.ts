// add_note: a note the lifter sees in the app. It lands at once, attributed
// to the AI, and can be undone from the change log.
import { NoteID } from "@topset/schema/ids.ts";
import { AddNoteOutput } from "@topset/schema/mcp/writeLog.ts";
import type { AddNoteInput } from "@topset/schema/mcp/writeLog.ts";
import type { z } from "zod";
import { notes } from "../db/notes.ts";
import type { Caller, Deps } from "./caller.ts";
import { recordChange } from "./changes.ts";
import { failure, isFailure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { newId } from "./ids.ts";
import { noteTargetLabel } from "./noteTargets.ts";
import { writeMeta } from "./rows.ts";
import { lintFields } from "./voiceLint.ts";
import { guardedWrite } from "./writeGuard.ts";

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
  if (lint !== null) {
    return lint;
  }
  const label = await noteTargetLabel(deps, caller, input.target);
  if (isFailure(label)) {
    return label;
  }
  const request = { output: AddNoteOutput, tool: "add_note", idempotencyKey: input.idempotency_key, input };
  return guardedWrite(deps, caller, {
    ...request,
    run: async ({ tx, now }): Promise<Output | Failure> => {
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
    },
  });
}
