// The lifter's answer to a draft: accept writes it into the plan, reject sets
// it aside. Both happen in the app; nothing an AI proposes reaches the plan
// without one of these, except session tweaks under auto-accept.
import { and, eq, sql } from "drizzle-orm";
import type { Proposal } from "@topset/schema/audit.ts";
import { ProgramChange } from "@topset/schema/changes.ts";
import type { ProposalID } from "@topset/schema/ids.ts";
import type { Transaction } from "../db/client.ts";
import { programs } from "../db/programs.ts";
import { proposals } from "../db/proposals.ts";
import type { Caller, Deps } from "./caller.ts";
import { recordChange } from "./changes.ts";
import { failure, isFailure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { applyChange } from "./programChange.ts";
import { writeVersion } from "./programVersions.ts";
import { loadProgram } from "./programs.ts";
import { dropDrafts, sweepProposals, toProposal } from "./proposals.ts";
import type { ProposalRow } from "./proposals.ts";
import type { Write } from "./writes.ts";

const notFound = (id: string): Failure =>
  failure("not_found", {
    message: `No proposal with id ${id}.`,
    fix: "Use a proposal id from get_program or list_changes.",
  });

/** A stored program_change payload: the change as proposed, with its effective week settled. */
const StoredChange = ProgramChange.required({ effective_from_week: true });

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

interface Accepted {
  readonly resultVersionId: ProposalRow["resultVersionId"];
  readonly before: unknown;
  readonly after: unknown;
}

async function acceptNewProgram(write: Write, row: ProposalRow): Promise<Accepted> {
  const { tx, caller, now } = write;
  if (row.programId === null) {
    throw new Error(`new_program proposal ${row.id} has no draft program`);
  }
  const touch = { updatedAt: now, updatedBy: caller.actor, rev: sql`${programs.rev} + 1` };
  const [previous] = await tx
    .update(programs)
    .set({ status: "inactive", ...touch })
    .where(and(eq(programs.athleteId, caller.athleteId), eq(programs.status, "active")))
    .returning({ id: programs.id });
  const [activated] = await tx
    .update(programs)
    .set({ status: "active", ...touch })
    .where(and(eq(programs.athleteId, caller.athleteId), eq(programs.id, row.programId)))
    .returning({ versionId: programs.currentVersionId });
  return {
    resultVersionId: activated?.versionId ?? null,
    before: { active_program_id: previous?.id ?? null },
    after: { program_id: row.programId },
  };
}

async function acceptChange(write: Write, row: ProposalRow): Promise<Accepted | Failure> {
  const found = row.programId === null ? null : await loadProgram(write.tx, write.caller, row.programId);
  if (found === null || found.version.id !== row.baseVersionId) {
    await setStatus(write, row, { status: "stale", decidedAt: write.now });
    return failure("stale_base_version", {
      message: "The program changed since this was proposed.",
      fix: "Ask the AI to redo it against the current version.",
    });
  }
  const payload = StoredChange.parse(row.payload);
  const effectiveFromWeek = payload.effective_from_week;
  const applied = applyChange(found.version, { changes: payload.changes, effectiveFromWeek, currentWeek: null });
  if (isFailure(applied)) {
    return applied;
  }
  const version = await writeVersion(write, {
    programId: found.program.id,
    parent: found.version,
    plan: applied.plan,
    effectiveFromWeek,
    reason: row.reason,
    proposalId: row.id,
    author: row.author,
    editedByUser: false,
  });
  return { resultVersionId: version.id, before: { version_id: found.version.id }, after: { version_id: version.id } };
}

async function accept(write: Write, row: ProposalRow): Promise<Accepted | Failure> {
  if (row.kind === "new_program") {
    return acceptNewProgram(write, row);
  }
  if (row.kind === "program_change") {
    return acceptChange(write, row);
  }
  return { resultVersionId: null, before: { status: "pending" }, after: { status: "accepted" } };
}

/** The lifter accepts a pending draft: a new program becomes active, a change becomes the next version. */
export async function acceptProposal(deps: Deps, caller: Caller, id: ProposalID): Promise<Proposal | Failure> {
  const now = deps.now();
  return deps.db.transaction(async (tx) => {
    const write = { tx, caller, now };
    await sweepProposals(write);
    const row = await lockProposal(tx, caller, id);
    if (row === null) {
      return notFound(id);
    }
    if (row.status !== "pending") {
      return notPending(row);
    }
    const result = await accept(write, row);
    if (isFailure(result)) {
      return result;
    }
    const decided = { status: "accepted" as const, decidedAt: now, decidedBy: caller.actor };
    const updated = await setStatus(write, row, { ...decided, resultVersionId: result.resultVersionId });
    await recordChange(write, {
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
  input: { id: ProposalID; note: string | null },
): Promise<Proposal | Failure> {
  const now = deps.now();
  return deps.db.transaction(async (tx) => {
    const write = { tx, caller, now };
    await sweepProposals(write);
    const row = await lockProposal(tx, caller, input.id);
    if (row === null) {
      return notFound(input.id);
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
