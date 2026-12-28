// The caller's active program and the version it currently runs on.
import { and, eq, inArray, isNull } from "drizzle-orm";
import type { ProgramID, VersionID } from "@topset/schema/ids.ts";
import type { Program, ProgramVersion } from "@topset/schema/program.ts";
import type { Database, Transaction } from "../db/client.ts";
import { programs, programVersions } from "../db/programs.ts";
import type { Caller, Deps } from "./caller.ts";
import { metaOf } from "./rows.ts";
import { storedDays } from "./storedDays.ts";

type ProgramRow = typeof programs.$inferSelect;
type VersionRow = typeof programVersions.$inferSelect;

export interface ActiveProgram {
  readonly program: Program;
  readonly version: ProgramVersion;
}

export function toProgram(row: ProgramRow): Program {
  return {
    id: row.id,
    ...metaOf(row),
    name: row.name,
    goal: row.goal,
    status: row.status,
    current_version_id: row.currentVersionId,
    started_on: row.startedOn,
    ended_on: row.endedOn,
    resumes: row.resumes,
    phase: row.phase,
    origin: row.origin,
  };
}

export function toVersion(row: VersionRow): ProgramVersion {
  return {
    id: row.id,
    ...metaOf(row),
    program_id: row.programId,
    number: row.number,
    parent_version_id: row.parentVersionId,
    weeks: row.weeks,
    deload: row.deload,
    ramp: row.ramp,
    schedule: row.schedule,
    progression: row.progression,
    effective_from_week: row.effectiveFromWeek,
    reason: row.reason,
    proposal_id: row.proposalId,
    edited_by_user: row.editedByUser,
    days: storedDays(row.days),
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

/** One of the caller's programs by id, with its current version. */
export async function getProgram(deps: Deps, caller: Caller, id: ProgramID): Promise<ActiveProgram | null> {
  return loadProgram(deps.db, caller, id);
}

/** One of the caller's programs with its current version, or null. Drafts and ended programs too. */
export async function loadProgram(
  db: Database | Transaction,
  caller: Caller,
  id: ProgramID,
): Promise<ActiveProgram | null> {
  const [row] = await db
    .select()
    .from(programs)
    .innerJoin(
      programVersions,
      and(eq(programVersions.athleteId, programs.athleteId), eq(programVersions.id, programs.currentVersionId)),
    )
    .where(and(eq(programs.athleteId, caller.athleteId), eq(programs.id, id), isNull(programs.deletedAt)));
  if (row === undefined) {
    return null;
  }
  return { program: toProgram(row.programs), version: toVersion(row.program_versions) };
}

export interface VersionLabel {
  readonly programName: string;
  readonly number: number;
  readonly days: ProgramVersion["days"];
}

/** Program versions by id, with their program's name, in one query. */
export async function versionsById(
  deps: Deps,
  caller: Caller,
  ids: readonly VersionID[],
): Promise<ReadonlyMap<VersionID, VersionLabel>> {
  if (ids.length === 0) {
    return new Map();
  }
  const rows = await deps.db
    .select({ id: programVersions.id, number: programVersions.number, days: programVersions.days, name: programs.name })
    .from(programVersions)
    .innerJoin(
      programs,
      and(eq(programs.athleteId, programVersions.athleteId), eq(programs.id, programVersions.programId)),
    )
    .where(and(eq(programVersions.athleteId, caller.athleteId), inArray(programVersions.id, [...new Set(ids)])));
  return new Map(
    rows.map((row) => [row.id, { programName: row.name, number: row.number, days: storedDays(row.days) }]),
  );
}
