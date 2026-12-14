// What undoing each kind of change does (Data & MCP contracts, "Undo does").
// A program change is undone by a new version with the earlier content, so
// version numbers only go up and nothing is lost.
import { and, eq, isNull, sql } from "drizzle-orm";
import { NoteID, ProgramID, ProposalID, SessionID, VersionID } from "@topset/schema/ids.ts";
import { blockWeek } from "@topset/training/periods.ts";
import { z } from "zod";
import type { changeEvents } from "../db/changes.ts";
import type { Transaction } from "../db/client.ts";
import { notes } from "../db/notes.ts";
import { programs } from "../db/programs.ts";
import { sessions } from "../db/sessions.ts";
import type { Caller } from "./caller.ts";
import { lockProposal, setStatus } from "./decideProposal.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { planOf } from "./programChange.ts";
import { loadVersion, writeVersion } from "./programVersions.ts";
import { loadProgram } from "./programs.ts";
import { dropDrafts } from "./proposals.ts";
import { blockOf } from "./periods.ts";
import { dropAdjustmentOverrides } from "./sessionOverrides.ts";

export type ChangeRow = typeof changeEvents.$inferSelect;

export interface Undone {
  readonly version: number | null;
  readonly display: string;
}

const notAllowed = (message: string, fix: string): Failure => failure("not_allowed", { message, fix });

export interface UndoContext {
  readonly tx: Transaction;
  readonly caller: Caller;
  readonly event: ChangeRow;
  readonly now: Date;
  /** The athlete's local date today. */
  readonly today: string;
}

const Fields = z.record(z.string(), z.unknown());

/** One field of a change's before or after, or null when it is missing or not that kind of id. */
function field<S extends z.ZodType>(value: unknown, key: string, schema: S): z.output<S> | null {
  const fields = Fields.safeParse(value);
  if (!fields.success) {
    return null;
  }
  const found = schema.safeParse(fields.data[key]);
  return found.success ? found.data : null;
}

interface VersionStep {
  readonly programId: ProgramID;
  readonly from: VersionID;
  readonly to: VersionID;
}

/** A new version with the content of the version before the change. Only the newest version can be undone. */
async function undoVersion(context: UndoContext, { programId, from, to }: VersionStep): Promise<Undone | Failure> {
  const found = await loadProgram(context.tx, context.caller, programId);
  if (found === null) {
    return notAllowed("That program no longer exists.", "Nothing to undo.");
  }
  if (found.version.id !== to) {
    return notAllowed("A newer version came after this change.", "Undo the newest change first (list_changes).");
  }
  const earlier = await loadVersion(context.tx, context.caller, from);
  if (earlier === null) {
    return notAllowed("The earlier version is missing.", "Nothing to undo.");
  }
  const week = blockWeek(blockOf(found), context.today) ?? 1;
  const version = await writeVersion(context, {
    programId,
    parent: found.version,
    plan: planOf({
      days: earlier.days,
      weeks: earlier.weeks,
      deload: earlier.deload,
      ramp: earlier.ramp,
      progression: earlier.progression,
    }),
    effectiveFromWeek: Math.min(Math.max(week, 1), earlier.weeks),
    reason: context.event.summary.slice(0, 140),
    proposalId: null,
    author: context.caller.actor,
    editedByUser: false,
  });
  return {
    version: version.number,
    display: `Version ${version.number} restores version ${earlier.number}: ${context.event.summary}`,
  };
}

/** Undoing an accepted new program: it goes inactive and the program it replaced comes back. */
async function undoActivation(context: UndoContext, programId: ProgramID, previous: ProgramID | null): Promise<Undone> {
  const { tx, caller, now } = context;
  const touch = { updatedAt: now, updatedBy: caller.actor, rev: sql`${programs.rev} + 1` };
  await tx
    .update(programs)
    .set({ status: "inactive", ...touch })
    .where(and(eq(programs.athleteId, caller.athleteId), eq(programs.id, programId)));
  if (previous !== null) {
    await tx
      .update(programs)
      .set({ status: "active", ...touch })
      .where(and(eq(programs.athleteId, caller.athleteId), eq(programs.id, previous)));
  }
  return {
    version: null,
    display: previous === null ? "The new program is no longer active." : "The earlier program is active again.",
  };
}

/** A decision that wrote nothing to the plan (a rejection, an accepted session tweak) goes back to pending. */
async function reopen(context: UndoContext, id: ProposalID): Promise<Undone | Failure> {
  const row = await lockProposal(context.tx, context.caller, id);
  if (row === null) {
    return notAllowed("That proposal no longer exists.", "Nothing to undo.");
  }
  if (row.expiresAt <= context.now) {
    return notAllowed(`"${row.title}" has expired.`, "Ask the AI to propose it again.");
  }
  await setStatus(context, row, { status: "pending", decidedAt: null, decidedBy: null, decisionNote: null });
  if (row.kind === "session_adjustment") {
    await dropAdjustmentOverrides(context, row.id);
  }
  if (row.kind === "new_program" && row.programId !== null) {
    await context.tx
      .update(programs)
      .set({ deletedAt: null, updatedAt: context.now })
      .where(and(eq(programs.athleteId, context.caller.athleteId), eq(programs.id, row.programId)));
  }
  return { version: null, display: `"${row.title}" is waiting for a decision again.` };
}

export async function undoDecision(context: UndoContext): Promise<Undone | Failure> {
  const { event } = context;
  const programAfter = field(event.after, "program_id", ProgramID);
  const versionAfter = field(event.after, "version_id", VersionID);
  const versionBefore = field(event.before, "version_id", VersionID);
  if (programAfter !== null) {
    return undoActivation(context, programAfter, field(event.before, "active_program_id", ProgramID));
  }
  if (versionAfter !== null && versionBefore !== null) {
    const found = await context.tx
      .select({ programId: programs.id })
      .from(programs)
      .where(and(eq(programs.athleteId, context.caller.athleteId), eq(programs.currentVersionId, versionAfter)));
    const programId = found[0]?.programId;
    if (programId === undefined) {
      return notAllowed("A newer version came after this change.", "Undo the newest change first (list_changes).");
    }
    return undoVersion(context, { programId, from: versionBefore, to: versionAfter });
  }
  return reopen(context, ProposalID.parse(event.entityId));
}

/** Undoing a proposal while it is pending withdraws it. */
export async function undoProposal(context: UndoContext): Promise<Undone | Failure> {
  const row = await lockProposal(context.tx, context.caller, ProposalID.parse(context.event.entityId));
  if (row?.status !== "pending") {
    return notAllowed("That proposal has already been decided.", "Undo its decision instead (list_changes).");
  }
  await setStatus(context, row, { status: "withdrawn", decidedAt: context.now, decidedBy: context.caller.actor });
  if (row.kind === "new_program") {
    await dropDrafts(context, [row.programId]);
  }
  return { version: null, display: `Withdrew "${row.title}".` };
}

/** An AI-logged session or an AI note is soft-deleted. */
export async function undoRow(context: UndoContext): Promise<Undone> {
  const { tx, caller, event, now } = context;
  const touch = { deletedAt: now, updatedAt: now, updatedBy: caller.actor };
  if (event.entityType === "session") {
    await tx
      .update(sessions)
      .set({ ...touch, rev: sql`${sessions.rev} + 1` })
      .where(
        and(
          eq(sessions.athleteId, caller.athleteId),
          eq(sessions.id, SessionID.parse(event.entityId)),
          isNull(sessions.deletedAt),
        ),
      );
    return { version: null, display: "The logged workout is deleted." };
  }
  await tx
    .update(notes)
    .set({ ...touch, rev: sql`${notes.rev} + 1` })
    .where(
      and(eq(notes.athleteId, caller.athleteId), eq(notes.id, NoteID.parse(event.entityId)), isNull(notes.deletedAt)),
    );
  return {
    version: null,
    display: event.action === "report.saved" ? "The report is deleted." : "The note is deleted.",
  };
}
