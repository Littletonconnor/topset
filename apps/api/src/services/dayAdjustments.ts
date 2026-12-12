// The dated changes a program carries: each live override, the week and day it
// changes, who made it, and the lifter's words behind an AI's. A rest day or a
// moved day changes when sessions are planned; every override is read back
// by get_program and get_sessions.
import type { AdjustOp } from "@topset/schema/changes.ts";
import type { ProgramID } from "@topset/schema/ids.ts";
import { and, asc, eq, isNull } from "drizzle-orm";
import { proposals } from "../db/proposals.ts";
import { sessionOverrides } from "../db/sessionOverrides.ts";
import type { Caller, Deps } from "./caller.ts";

export interface DayAdjustment {
  readonly week: number;
  readonly dayKey: string;
  readonly changes: readonly AdjustOp[];
  /** The proposal's reason for an AI's adjustment; null for the lifter's own "This week only". */
  readonly reason: string | null;
  /** The AI that proposed it, else who made it: "Claude", "You". */
  readonly by: string;
}

/** Every live override of one program, oldest first, so later ones apply last. */
export async function loadDayAdjustments(deps: Deps, caller: Caller, programId: ProgramID): Promise<DayAdjustment[]> {
  const rows = await deps.db
    .select({
      week: sessionOverrides.week,
      dayKey: sessionOverrides.dayKey,
      changes: sessionOverrides.changes,
      createdBy: sessionOverrides.createdBy,
      reason: proposals.reason,
      author: proposals.author,
    })
    .from(sessionOverrides)
    .leftJoin(
      proposals,
      and(eq(proposals.athleteId, sessionOverrides.athleteId), eq(proposals.id, sessionOverrides.proposalId)),
    )
    .where(
      and(
        eq(sessionOverrides.athleteId, caller.athleteId),
        eq(sessionOverrides.programId, programId),
        isNull(sessionOverrides.deletedAt),
      ),
    )
    .orderBy(asc(sessionOverrides.createdAt), asc(sessionOverrides.id));
  return rows.map((row) => ({
    week: row.week,
    dayKey: row.dayKey,
    changes: row.changes,
    reason: row.reason,
    by: row.author?.name ?? row.createdBy.name,
  }));
}

/** The ops that apply to one week's day, in the order they were made. */
export function opsFor(adjustments: readonly DayAdjustment[], week: number, dayKey: string): AdjustOp[] {
  return adjustments.filter((a) => a.week === week && a.dayKey === dayKey).flatMap((a) => a.changes);
}
