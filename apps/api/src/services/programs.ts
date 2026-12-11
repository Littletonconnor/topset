// The caller's active program and the version it currently runs on.
import { and, eq, isNull } from "drizzle-orm";
import type { Program, ProgramVersion } from "@topset/schema/program.ts";
import { programs, programVersions } from "../db/programs.ts";
import type { Caller, Deps } from "./caller.ts";
import { metaOf } from "./rows.ts";

type ProgramRow = typeof programs.$inferSelect;
type VersionRow = typeof programVersions.$inferSelect;

export interface ActiveProgram {
  readonly program: Program;
  readonly version: ProgramVersion;
}

function toProgram(row: ProgramRow): Program {
  return {
    id: row.id,
    ...metaOf(row),
    name: row.name,
    goal: row.goal,
    status: row.status,
    current_version_id: row.currentVersionId,
    started_on: row.startedOn,
    ended_on: row.endedOn,
    origin: row.origin,
  };
}

function toVersion(row: VersionRow): ProgramVersion {
  return {
    id: row.id,
    ...metaOf(row),
    program_id: row.programId,
    number: row.number,
    parent_version_id: row.parentVersionId,
    weeks: row.weeks,
    deload: row.deload,
    progression: row.progression,
    effective_from_week: row.effectiveFromWeek,
    reason: row.reason,
    proposal_id: row.proposalId,
    edited_by_user: row.editedByUser,
    days: row.days,
  };
}

/** One query: the active program joined to its current version, both the caller's. */
export async function getActiveProgram(deps: Deps, caller: Caller): Promise<ActiveProgram | null> {
  const [row] = await deps.db
    .select()
    .from(programs)
    .innerJoin(
      programVersions,
      and(eq(programVersions.athleteId, programs.athleteId), eq(programVersions.id, programs.currentVersionId)),
    )
    .where(and(eq(programs.athleteId, caller.athleteId), eq(programs.status, "active"), isNull(programs.deletedAt)));
  if (row === undefined) {
    return null;
  }
  return { program: toProgram(row.programs), version: toVersion(row.program_versions) };
}
