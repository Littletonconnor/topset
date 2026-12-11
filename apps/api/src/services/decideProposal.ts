// The lifter's answer to a draft: accept writes it into the plan, reject sets
// it aside. Both happen in the app; nothing an AI proposes reaches the plan
// without one of these, except session tweaks under auto-accept.
import { and, eq, sql } from "drizzle-orm";
import type { Proposal, ProposalAcceptance } from "@topset/schema/audit.ts";
import type { z } from "zod";
import type { ChangeID, ProposalID } from "@topset/schema/ids.ts";
import type { Transaction } from "../db/client.ts";
import { changeEvents } from "../db/changes.ts";
import { proposals } from "../db/proposals.ts";
import type { Caller, Deps } from "./caller.ts";
import { recordChange } from "./changes.ts";
import { failure, isFailure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { accept } from "./acceptDraft.ts";
import { dropDrafts, sweepProposals, toProposal } from "./proposals.ts";
import type { ProposalRow } from "./proposals.ts";
import type { Write } from "./writes.ts";

type Ids = z.infer<typeof ProposalAcceptance>;

const notFound = (id: string): Failure =>
  failure("not_found", {
    message: `No proposal with id ${id}.`,
    fix: "Use a proposal id from get_program or list_changes.",
  });

/** The caller's proposal, locked for the rest of the transaction. */
export async function lockProposal(tx: Transaction, caller: Caller, id: ProposalID): Promise<ProposalRow | null> {
  const [row] = await tx
    .select()
    .from(proposals)
    .where(and(eq(proposals.athleteId, caller.athleteId), eq(proposals.id, id)))
    .for("update");
  return row ?? null;
}

export function notPending(row: ProposalRow): Failure {
  const stale = row.status === "stale";
  return failure(stale ? "stale_base_version" : "not_allowed", {
    message: `"${row.title}" is ${row.status}, not pending.`,
    fix: stale
      ? "Read get_program and propose again against the current version."
      : "Only a pending proposal can be decided or withdrawn.",
  });
}

type StatusChange = Partial<ProposalRow> & Pick<ProposalRow, "status">;

export async function setStatus({ tx, caller, now }: Write, row: Pick<ProposalRow, "id">, change: StatusChange) {
  const [updated] = await tx
    .update(proposals)
    .set({ ...change, updatedAt: now, updatedBy: caller.actor, rev: sql`${proposals.rev} + 1` })
    .where(and(eq(proposals.athleteId, caller.athleteId), eq(proposals.id, row.id)))
    .returning();
  if (updated === undefined) {
    throw new Error(`Proposal ${row.id} vanished mid-transaction`);
  }
  return updated;
}

/**
 * Whether this decision was already made under this change id: the phone
 * resends when an answer is lost, and the second send must not fail.
 */
async function alreadyDecided(write: Write, row: ProposalRow, changeId: ChangeID | undefined): Promise<boolean> {
  if (changeId === undefined || row.status === "pending") {
    return false;
  }
  const [event] = await write.tx
    .select({ entityId: changeEvents.entityId })
    .from(changeEvents)
    .where(and(eq(changeEvents.athleteId, write.caller.athleteId), eq(changeEvents.id, changeId)));
  return event?.entityId === row.id;
}

/**
 * The lifter accepts a pending draft: a new program becomes active, a change
 * becomes the next version, a session adjustment becomes that week's override.
 * `ids` are the ones the phone already gave what this writes.
 */
export async function acceptProposal(
  deps: Deps,
  caller: Caller,
  input: { id: ProposalID; ids?: Ids },
): Promise<Proposal | Failure> {
  const { id, ids = {} } = input;
  const now = deps.now();
  return deps.db.transaction(async (tx) => {
    const write = { tx, caller, now };
    await sweepProposals(write);
    const row = await lockProposal(tx, caller, id);
    if (row === null) {
      return notFound(id);
    }
    if (await alreadyDecided(write, row, ids.change_id)) {
      return toProposal(row);
    }
    if (row.status !== "pending") {
      return notPending(row);
    }
    const result = await accept(write, row, ids);
    if (isFailure(result)) {
      if (result.error.code === "stale_base_version") {
        await setStatus(write, row, { status: "stale", decidedAt: now });
      }
      return result;
    }
    const decided = { status: "accepted" as const, decidedAt: now, decidedBy: caller.actor };
    const updated = await setStatus(write, row, { ...decided, resultVersionId: result.resultVersionId });
    await recordChange(write, {
      id: ids.change_id,
      action: "proposal.decided",
      entity: { type: "proposal", id },
      summary: `${row.title} · you accepted`,
      reason: row.reason,
      before: result.before,
      after: result.after,
      undoable: true,
    });
    return toProposal(updated);
  });
}

/** The lifter sets a pending draft aside. The AI sees it, with the note, in get_program. */
export async function rejectProposal(
  deps: Deps,
  caller: Caller,
  input: { id: ProposalID; note: string | null; changeId?: ChangeID | undefined },
): Promise<Proposal | Failure> {
  const now = deps.now();
  return deps.db.transaction(async (tx) => {
    const write = { tx, caller, now };
    await sweepProposals(write);
    const row = await lockProposal(tx, caller, input.id);
    if (row === null) {
      return notFound(input.id);
    }
    if (await alreadyDecided(write, row, input.changeId)) {
      return toProposal(row);
    }
    if (row.status !== "pending") {
      return notPending(row);
    }
    const decided = { status: "rejected" as const, decidedAt: now, decidedBy: caller.actor, decisionNote: input.note };
    const updated = await setStatus(write, row, decided);
    if (row.kind === "new_program") {
      await dropDrafts(write, [row.programId]);
    }
    await recordChange(write, {
      id: input.changeId,
      action: "proposal.decided",
      entity: { type: "proposal", id: row.id },
      summary: `${row.title} · you rejected`,
      reason: input.note,
      before: { status: "pending" },
      after: { status: "rejected" },
      undoable: true,
    });
    return toProposal(updated);
  });
}
