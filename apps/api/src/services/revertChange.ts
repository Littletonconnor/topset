// revert_change, and Undo in the app's change log. An AI may undo only what
// its own connection did; the lifter may undo anything undoable. Either way
// the undo is itself a change, pointing at the one it undid.
import { and, eq, sql } from "drizzle-orm";
import type { ChangeID } from "@topset/schema/ids.ts";
import { RevertChangeOutput } from "@topset/schema/mcp/writeLog.ts";
import type { RevertChangeInput } from "@topset/schema/mcp/writeLog.ts";
import type { z } from "zod";
import { changeEvents } from "../db/changes.ts";
import type { Transaction } from "../db/client.ts";
import { proposals } from "../db/proposals.ts";
import type { Caller, Deps } from "./caller.ts";
import { recordChange } from "./changes.ts";
import type { Write } from "./writes.ts";
import { failure, isFailure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { localDate } from "./periods.ts";
import { getAthlete } from "./athletes.ts";
import { undoDecision, undoProposal, undoRow } from "./revertActions.ts";
import type { ChangeRow, Undone, UndoContext } from "./revertActions.ts";
import { sweepProposals } from "./proposals.ts";
import { lintFields } from "./voiceLint.ts";
import { guardedWrite } from "./writeGuard.ts";

type Input = z.infer<typeof RevertChangeInput>;
type Output = z.input<typeof RevertChangeOutput>;

export interface Reverted {
  readonly changeId: ChangeID;
  readonly undone: Undone;
  /** Pending drafts the undo made stale. */
  readonly staled: string[];
}

function refusal(event: ChangeRow | undefined, caller: Caller, id: ChangeID): Failure | null {
  if (event === undefined) {
    return failure("not_found", { message: `No change with id ${id}.`, fix: "Use an id from list_changes." });
  }
  if (caller.actor.kind === "ai" && event.connectionId !== caller.actor.connection_id) {
    return failure("not_owner", {
      message: `${event.actor.name} made that change, not this connection.`,
      fix: "Revert only rows list_changes marks yours: true. The lifter can undo anything in the app.",
    });
  }
  if (event.revertedBy !== null) {
    return failure("not_allowed", { message: "That change is already undone.", fix: "Nothing to do." });
  }
  if (!event.undoable) {
    return failure("not_allowed", {
      message: `"${event.summary}" can't be undone.`,
      fix: "Logged sets belong to the lifter; propose a change instead.",
    });
  }
  return null;
}

/** What undoes each kind of change. Changes left out are undone in the app, or not at all. */
const UNDO: Partial<Record<ChangeRow["action"], (context: UndoContext) => Promise<Undone | Failure>>> = {
  "proposal.created": undoProposal,
  "proposal.decided": undoDecision,
  "session.logged": undoRow,
  "note.added": undoRow,
  "report.saved": undoRow,
};

async function undo(context: UndoContext): Promise<Undone | Failure> {
  const handler = UNDO[context.event.action];
  if (handler !== undefined) {
    return handler(context);
  }
  return failure("not_allowed", {
    message: `Undo of ${context.event.action} isn't supported.`,
    fix: "Undo it in the app's change log.",
  });
}

async function pendingChangeTitles(tx: Transaction, caller: Caller): Promise<Map<string, string>> {
  const rows = await tx
    .select({ id: proposals.id, title: proposals.title })
    .from(proposals)
    .where(
      and(
        eq(proposals.athleteId, caller.athleteId),
        eq(proposals.status, "pending"),
        eq(proposals.kind, "program_change"),
      ),
    );
  return new Map(rows.map((row) => [row.id, row.title]));
}

/** Undoes one change inside a transaction and logs the undo. */
export async function revertInTransaction(
  write: Write,
  input: { id: ChangeID; reason: string | null; today: string; undoId?: ChangeID | undefined },
): Promise<Reverted | Failure> {
  const { tx, caller, now } = write;
  const [event] = await tx
    .select()
    .from(changeEvents)
    .where(and(eq(changeEvents.athleteId, caller.athleteId), eq(changeEvents.id, input.id)))
    .for("update");
  if (input.undoId !== undefined && event?.revertedBy === input.undoId) {
    // The phone resent an undo whose answer it never heard.
    return { changeId: input.undoId, undone: { version: null, display: "Already undone." }, staled: [] };
  }
  const refused = refusal(event, caller, input.id);
  if (refused !== null || event === undefined) {
    return refused ?? failure("not_found", { message: "No change.", fix: "Use list_changes." });
  }
  const pendingBefore = await pendingChangeTitles(tx, caller);
  const undone = await undo({ tx, caller, event, now, today: input.today });
  if (isFailure(undone)) {
    return undone;
  }
  await sweepProposals({ tx, caller, now });
  const pendingAfter = await pendingChangeTitles(tx, caller);
  const staled = [...pendingBefore]
    .filter(([id]) => !pendingAfter.has(id))
    .map(([, title]) => `The pending proposal "${title}" was written against the old version; it is now stale.`);
  const changeId = await recordChange(
    { tx, caller, now },
    {
      id: input.undoId,
      action: "change.reverted",
      entity: { type: "change", id: event.id },
      summary: `Undid: ${event.summary}`,
      reason: input.reason,
      before: { change_id: event.id },
      after: null,
      undoable: false,
      revertOf: event.id,
    },
  );
  await tx
    .update(changeEvents)
    .set({ revertedBy: changeId, updatedAt: now, rev: sql`${changeEvents.rev} + 1` })
    .where(and(eq(changeEvents.athleteId, caller.athleteId), eq(changeEvents.id, event.id)));
  return { changeId, undone, staled };
}

async function today(deps: Deps, caller: Caller): Promise<string> {
  const athlete = await getAthlete(deps, caller);
  return localDate(deps.now(), athlete?.tz ?? "UTC");
}

/** The lifter's Undo in the app. `undoId` is the id the phone gave the undo in its own log. */
export async function undoChange(
  deps: Deps,
  caller: Caller,
  input: { id: ChangeID; undoId?: ChangeID | undefined },
): Promise<Reverted | Failure> {
  const local = await today(deps, caller);
  const now = deps.now();
  return deps.db.transaction(async (tx) =>
    revertInTransaction({ tx, caller, now }, { id: input.id, reason: null, today: local, undoId: input.undoId }),
  );
}

/** revert_change: an AI undoes one of its own changes. */
export async function revertChange(deps: Deps, caller: Caller, input: Input): Promise<Output | Failure> {
  const lint = lintFields({ reason: input.reason });
  if (lint !== null) {
    return lint;
  }
  const local = await today(deps, caller);
  const request = {
    output: RevertChangeOutput,
    tool: "revert_change",
    idempotencyKey: input.idempotency_key,
    input,
  };
  return guardedWrite(deps, caller, {
    ...request,
    run: async (write): Promise<Output | Failure> => {
      const reverted = await revertInTransaction(write, { id: input.change_id, reason: input.reason, today: local });
      if (isFailure(reverted)) {
        return reverted;
      }
      return {
        status: "reverted",
        change_id: reverted.changeId,
        app_link: null,
        message: `${reverted.undone.display} The lifter sees the undo in the change log.`,
        warnings: reverted.staled,
        result: reverted.undone,
      };
    },
  });
}
