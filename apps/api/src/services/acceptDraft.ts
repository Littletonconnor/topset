// What accepting each kind of draft writes: a new program becomes active, a
// change becomes the next version, a session adjustment becomes that week's
// override. Each takes the ids the phone already gave what it writes.
import { and, eq, sql } from "drizzle-orm";
import type { ProposalAcceptance } from "@topset/schema/audit.ts";
import { ProgramChange } from "@topset/schema/changes.ts";
import type { z } from "zod";
import { programs, programVersions } from "../db/programs.ts";
import { failure, isFailure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { applyChange } from "./programChange.ts";
import { writeVersion } from "./programVersions.ts";
import { loadProgram } from "./programs.ts";
import type { ProposalRow } from "./proposals.ts";
import { overrideFromAdjustment } from "./sessionOverrides.ts";
import type { Write } from "./writes.ts";

type Ids = z.infer<typeof ProposalAcceptance>;

/** A stored program_change payload: the change as proposed, with its effective week settled. */
const StoredChange = ProgramChange.required({ effective_from_week: true });

export interface Accepted {
  readonly resultVersionId: ProposalRow["resultVersionId"];
  readonly before: unknown;
  readonly after: unknown;
}

/**
 * Gives the draft's version 1 the id the phone already uses for it. Only the
 * draft program points at it, and nothing outside this proposal has read it.
 */
async function renameDraftVersion(write: Write, row: ProposalRow, id: Ids["version_id"]) {
  const { tx, caller } = write;
  const draft = row.programId === null ? null : await loadProgram(tx, caller, row.programId);
  if (id === undefined || draft === null || draft.version.id === id) {
    return;
  }
  await tx
    .update(programVersions)
    .set({ id })
    .where(and(eq(programVersions.athleteId, caller.athleteId), eq(programVersions.id, draft.version.id)));
  await tx
    .update(programs)
    .set({ currentVersionId: id })
    .where(and(eq(programs.athleteId, caller.athleteId), eq(programs.id, draft.program.id)));
}

async function acceptNewProgram(write: Write, row: ProposalRow, ids: Ids): Promise<Accepted> {
  const { tx, caller, now } = write;
  if (row.programId === null) {
    throw new Error(`new_program proposal ${row.id} has no draft program`);
  }
  await renameDraftVersion(write, row, ids.version_id);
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

async function acceptChange(write: Write, row: ProposalRow, ids: Ids): Promise<Accepted | Failure> {
  const found = row.programId === null ? null : await loadProgram(write.tx, write.caller, row.programId);
  if (found === null || found.version.id !== row.baseVersionId) {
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
    id: ids.version_id,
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

export async function accept(write: Write, row: ProposalRow, ids: Ids): Promise<Accepted | Failure> {
  if (row.kind === "new_program") {
    return acceptNewProgram(write, row, ids);
  }
  if (row.kind === "program_change") {
    return acceptChange(write, row, ids);
  }
  const overrideId = await overrideFromAdjustment(write, row, ids.override_id);
  return {
    resultVersionId: null,
    before: { status: "pending" },
    after: { status: "accepted", override_id: overrideId },
  };
}
