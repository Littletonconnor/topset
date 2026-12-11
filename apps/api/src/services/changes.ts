// Writing to the change log. Every write makes one event in the same
// transaction as the write itself, so the log and the data never disagree.
import type { ChangeAction } from "@topset/schema/audit.ts";
import { ChangeID } from "@topset/schema/ids.ts";
import { changeEvents } from "../db/changes.ts";
import type { Write } from "./writes.ts";
import { newId } from "./ids.ts";
import { writeMeta } from "./rows.ts";

export interface NewChange {
  /** The id the phone already gave this change in its own log; made here when absent. */
  readonly id?: ChangeID | undefined;
  readonly action: ChangeAction;
  readonly entity: { readonly type: string; readonly id: string };
  /** "Added lateral raises to Push A · you accepted". At most 120 characters. */
  readonly summary: string;
  readonly reason: string | null;
  /** Version ids for programs; field values for sets and settings. */
  readonly before?: unknown;
  readonly after?: unknown;
  readonly undoable: boolean;
  readonly revertOf?: ChangeID;
}

const MAX_SUMMARY = 120;

function clip(text: string): string {
  return text.length <= MAX_SUMMARY ? text : `${text.slice(0, MAX_SUMMARY - 1)}…`;
}

export async function recordChange({ tx, caller, now }: Write, change: NewChange): Promise<ChangeID> {
  const id = change.id ?? newId("chg", ChangeID);
  await tx.insert(changeEvents).values({
    id,
    ...writeMeta(caller, now),
    at: now,
    actor: caller.actor,
    connectionId: caller.actor.connection_id,
    action: change.action,
    entityType: change.entity.type,
    entityId: change.entity.id,
    summary: clip(change.summary),
    reason: change.reason,
    before: change.before ?? null,
    after: change.after ?? null,
    undoable: change.undoable,
    revertOf: change.revertOf ?? null,
  });
  return id;
}
