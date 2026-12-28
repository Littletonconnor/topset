// Writing program versions. A version is never edited: each accepted change,
// and each undo, writes the next number and points the program at it.
import { and, eq, sql } from "drizzle-orm";
import type { Actor } from "@topset/schema/attribution.ts";
import { VersionID } from "@topset/schema/ids.ts";
import type { ProgramID, ProposalID } from "@topset/schema/ids.ts";
import type { ProgramVersion } from "@topset/schema/program.ts";
import type { Transaction } from "../db/client.ts";
import { programs, programVersions } from "../db/programs.ts";
import type { Caller } from "./caller.ts";
import type { Write } from "./writes.ts";
import { newId } from "./ids.ts";
import type { PlanState } from "./programApply.ts";
import { toVersion } from "./programs.ts";

export interface NewVersion {
  /** The id the phone already gave this version; made here when absent. */
  readonly id?: VersionID | undefined;
  readonly programId: ProgramID;
  readonly parent: Pick<ProgramVersion, "id" | "number">;
  readonly plan: PlanState;
  readonly effectiveFromWeek: number;
  readonly reason: string | null;
  readonly proposalId: ProposalID | null;
  /** Who made the content: the AI for an accepted draft. The caller is who saved it. */
  readonly author: Actor;
  readonly editedByUser: boolean;
}

/** Writes the next version and makes it the program's current one. */
export async function writeVersion({ tx, caller, now }: Write, version: NewVersion) {
  const id = version.id ?? newId("ver", VersionID);
  const number = version.parent.number + 1;
  await tx.insert(programVersions).values({
    id,
    athleteId: caller.athleteId,
    createdAt: now,
    createdBy: version.author,
    updatedAt: now,
    updatedBy: caller.actor,
    programId: version.programId,
    number,
    parentVersionId: version.parent.id,
    weeks: version.plan.weeks,
    deload: version.plan.deload,
    ramp: version.plan.ramp,
    schedule: version.plan.schedule,
    progression: version.plan.progression,
    effectiveFromWeek: version.effectiveFromWeek,
    reason: version.reason,
    proposalId: version.proposalId,
    editedByUser: version.editedByUser,
    days: version.plan.days,
  });
  await tx
    .update(programs)
    .set({ currentVersionId: id, updatedAt: now, updatedBy: caller.actor, rev: sql`${programs.rev} + 1` })
    .where(and(eq(programs.athleteId, caller.athleteId), eq(programs.id, version.programId)));
  return { id, number };
}

/** One of the caller's versions by id. */
export async function loadVersion(tx: Transaction, caller: Caller, id: VersionID): Promise<ProgramVersion | null> {
  const [row] = await tx
    .select()
    .from(programVersions)
    .where(and(eq(programVersions.athleteId, caller.athleteId), eq(programVersions.id, id)));
  return row === undefined ? null : toVersion(row);
}
