// Per-week overrides: one planned session changed for one week only. The
// lifter makes them on the phone ("This week only"); an accepted session
// adjustment makes one here. Undo soft-deletes, so a phone learns of it.
import { and, eq, isNull, sql } from "drizzle-orm";
import { SessionAdjustment } from "@topset/schema/changes.ts";
import { SessionOverrideID } from "@topset/schema/ids.ts";
import type { ProgramID, ProposalID } from "@topset/schema/ids.ts";
import type { SessionOverride, SessionOverrideUpload } from "@topset/schema/sessionOverride.ts";
import { blockWeek } from "@topset/training/periods.ts";
import { sessionOverrides } from "../db/sessionOverrides.ts";
import { newId } from "./ids.ts";
import { blockOf } from "./periods.ts";
import { loadProgram } from "./programs.ts";
import type { ProposalRow } from "./proposals.ts";
import { metaOf, writeMeta } from "./rows.ts";
import type { Write } from "./writes.ts";

export type OverrideRow = typeof sessionOverrides.$inferSelect;

export function toSessionOverride(row: OverrideRow): SessionOverride {
  return {
    id: row.id,
    ...metaOf(row),
    program_id: row.programId,
    week: row.week,
    day_key: row.dayKey,
    changes: row.changes,
    proposal_id: row.proposalId,
  };
}

/**
 * The override an accepted session adjustment becomes, in its program's week
 * for the adjustment's date. Nothing is written when the program is gone or
 * the date falls outside it.
 */
export async function overrideFromAdjustment(
  write: Write,
  row: Pick<ProposalRow, "id" | "programId" | "payload">,
  id: SessionOverrideID | undefined,
): Promise<SessionOverrideID | null> {
  const { tx, caller, now } = write;
  const found = row.programId === null ? null : await loadProgram(tx, caller, row.programId);
  const adjustment = SessionAdjustment.safeParse(row.payload);
  if (found === null || !adjustment.success || adjustment.data.day_key === undefined) {
    return null;
  }
  const week = blockWeek(blockOf(found), adjustment.data.date);
  if (week === null || week < 1 || week > found.version.weeks) {
    return null;
  }
  const overrideId = id ?? newId("ovr", SessionOverrideID);
  await tx.insert(sessionOverrides).values({
    id: overrideId,
    ...writeMeta(caller, now),
    programId: found.program.id,
    week,
    dayKey: adjustment.data.day_key,
    changes: adjustment.data.changes,
    proposalId: row.id,
  });
  return overrideId;
}

/** Soft-deletes the overrides an adjustment made, when its acceptance is undone. */
export async function dropAdjustmentOverrides({ tx, caller, now }: Write, proposalId: ProposalID): Promise<void> {
  await tx
    .update(sessionOverrides)
    .set({ deletedAt: now, updatedAt: now, updatedBy: caller.actor, rev: sql`${sessionOverrides.rev} + 1` })
    .where(
      and(
        eq(sessionOverrides.athleteId, caller.athleteId),
        eq(sessionOverrides.proposalId, proposalId),
        isNull(sessionOverrides.deletedAt),
      ),
    );
}

/**
 * Stores the phone's overrides of one program in one statement: new ones are
 * inserted, known ones replaced, so an undone override arrives deleted. An id
 * that belongs to another program is left alone.
 */
export async function writeUploadedOverrides(
  write: Write,
  programId: ProgramID,
  overrides: readonly SessionOverrideUpload[],
): Promise<void> {
  if (overrides.length === 0) {
    return;
  }
  const { tx, caller, now } = write;
  await tx
    .insert(sessionOverrides)
    .values(
      overrides.map((override) => ({
        id: override.id,
        ...writeMeta(caller, now),
        createdAt: new Date(override.created_at),
        programId,
        week: override.week,
        dayKey: override.day_key,
        changes: override.changes,
        proposalId: override.proposal_id,
        deletedAt: override.deleted_at === null ? null : new Date(override.deleted_at),
      })),
    )
    .onConflictDoUpdate({
      target: [sessionOverrides.athleteId, sessionOverrides.id],
      set: {
        week: sql`excluded.week`,
        dayKey: sql`excluded.day_key`,
        changes: sql`excluded.changes`,
        deletedAt: sql`excluded.deleted_at`,
        updatedAt: now,
        updatedBy: caller.actor,
        rev: sql`${sessionOverrides.rev} + 1`,
      },
      setWhere: eq(sessionOverrides.programId, programId),
    });
}
