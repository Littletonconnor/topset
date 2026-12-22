// AI drafts: storing them, the one-pending-per-subject rule, and the sweep
// that ends drafts the world has moved past (expired, or stale because the
// program moved on). Proposing, deciding and undoing build on these.
import { and, eq, inArray, lte, ne, sql } from "drizzle-orm";
import { Proposal } from "@topset/schema/audit.ts";
import type { Diff } from "@topset/schema/audit.ts";
import { ProposalID } from "@topset/schema/ids.ts";
import type { ProgramID, VersionID } from "@topset/schema/ids.ts";
import type { Database, Transaction } from "../db/client.ts";
import { programs } from "../db/programs.ts";
import { proposals } from "../db/proposals.ts";
import type { Caller } from "./caller.ts";
import type { Write } from "./writes.ts";
import { recordChange } from "./changes.ts";
import { newId } from "./ids.ts";
import { openLink } from "./openLink.ts";
import { instantOrNull, metaOf, writeMeta } from "./rows.ts";
import { writer } from "./caller.ts";

export type ProposalRow = typeof proposals.$inferSelect;
export type ProposalKind = ProposalRow["kind"];

/** Drafts wait this long for an answer. Session adjustments end with their session's day. */
export const PROPOSAL_LIFETIME_DAYS = 14;

export const appLink = (id: ProposalID): string => openLink("proposals", id);

/** A stored draft as the contract shapes it; the payload is checked against its kind. */
export function toProposal(row: ProposalRow): Proposal {
  return Proposal.parse({
    id: row.id,
    ...metaOf(row),
    author: row.author,
    program_id: row.programId,
    base_version_id: row.baseVersionId,
    title: row.title,
    reason: row.reason,
    diff: row.diff,
    status: row.status,
    decided_at: instantOrNull(row.decidedAt),
    decided_by: row.decidedBy,
    edited_by_user: row.editedByUser,
    result_version_id: row.resultVersionId,
    expires_at: row.expiresAt.toISOString(),
    idempotency_key: row.idempotencyKey,
    kind: row.kind,
    payload: row.payload,
  });
}

/** Soft-deletes the draft programs of new-program drafts that ended without being accepted. */
export async function dropDrafts({ tx, caller, now }: Write, programIds: readonly (ProgramID | null)[]) {
  const ids = programIds.filter((id): id is ProgramID => id !== null);
  if (ids.length === 0) {
    return;
  }
  await tx
    .update(programs)
    .set({ deletedAt: now, updatedAt: now, updatedBy: caller.actor, rev: sql`${programs.rev} + 1` })
    .where(and(eq(programs.athleteId, caller.athleteId), inArray(programs.id, ids), eq(programs.status, "draft")));
}

/** The caller's pending program changes whose base version is no longer the program's current one. */
export const staleDrafts = (db: Database | Transaction, caller: Caller) =>
  db
    .select({ id: proposals.id })
    .from(proposals)
    .innerJoin(programs, and(eq(programs.athleteId, proposals.athleteId), eq(programs.id, proposals.programId)))
    .where(
      and(
        eq(proposals.athleteId, caller.athleteId),
        eq(proposals.status, "pending"),
        eq(proposals.kind, "program_change"),
        ne(programs.currentVersionId, proposals.baseVersionId),
      ),
    );

/** The caller's pending drafts past their date. */
export const expiredBy = (caller: Caller, now: Date) =>
  and(eq(proposals.athleteId, caller.athleteId), eq(proposals.status, "pending"), lte(proposals.expiresAt, now));

/**
 * Ends pending drafts the world has moved past: expired ones, and program
 * changes whose base version is no longer the program's current one.
 */
export async function sweepProposals(write: Write): Promise<void> {
  const { tx, caller, now } = write;
  const ended = { status: "expired" as const, decidedAt: now, updatedAt: now, rev: sql`${proposals.rev} + 1` };
  const expired = await tx
    .update(proposals)
    .set(ended)
    .where(expiredBy(caller, now))
    .returning({ programId: proposals.programId, kind: proposals.kind });
  await dropDrafts(
    write,
    expired.filter((row) => row.kind === "new_program").map((row) => row.programId),
  );
  await tx
    .update(proposals)
    .set({ ...ended, status: "stale" })
    .where(and(eq(proposals.athleteId, caller.athleteId), inArray(proposals.id, staleDrafts(tx, caller))));
}

/** Marks this connection's pending draft on the same subject superseded. One pending per subject per connection. */
async function supersede(write: Write, draft: { kind: ProposalKind; subject: string }) {
  const { tx, caller, now } = write;
  const replaced = await tx
    .update(proposals)
    .set({ status: "superseded", decidedAt: now, updatedAt: now, rev: sql`${proposals.rev} + 1` })
    .where(
      and(
        eq(proposals.athleteId, caller.athleteId),
        eq(proposals.connectionId, writer(caller)),
        eq(proposals.kind, draft.kind),
        eq(proposals.subject, draft.subject),
        eq(proposals.status, "pending"),
      ),
    )
    .returning({ id: proposals.id, programId: proposals.programId, title: proposals.title });
  if (draft.kind === "new_program") {
    await dropDrafts(
      write,
      replaced.map((row) => row.programId),
    );
  }
  return replaced;
}

export interface NewProposal {
  readonly kind: ProposalKind;
  readonly subject: string;
  readonly programId: ProgramID | null;
  readonly baseVersionId: VersionID | null;
  readonly title: string;
  readonly reason: string;
  readonly payload: unknown;
  readonly diff: Diff;
  readonly warnings: string[];
  readonly expiresAt: Date;
  readonly idempotencyKey: string;
}

/** Stores a pending draft, superseding this connection's earlier one on the subject, and logs it. */
export async function insertProposal(write: Write, draft: NewProposal) {
  const { tx, caller, now } = write;
  await sweepProposals(write);
  const replaced = await supersede(write, draft);
  const id = newId("prp", ProposalID);
  const [row] = await tx
    .insert(proposals)
    .values({
      id,
      ...writeMeta(caller, now),
      connectionId: writer(caller),
      author: caller.actor,
      status: "pending",
      ...draft,
    })
    .returning();
  if (row === undefined) {
    throw new Error("Inserting a proposal returned no row");
  }
  const changeId = await recordChange(
    { tx, caller, now },
    {
      action: "proposal.created",
      entity: { type: "proposal", id },
      summary: `${caller.actor.name} proposed: ${draft.title}`,
      reason: draft.reason,
      after: { proposal_id: id, status: "pending" },
      undoable: true,
    },
  );
  const warnings = replaced.map((old) => `Replaced your earlier pending proposal "${old.title}".`);
  return { row, changeId, warnings };
}
