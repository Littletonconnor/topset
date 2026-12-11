// GET /v1/programs: every program the lifter has, with all its versions and
// overrides, for a phone restoring from the server or catching up. AI drafts
// stay out: the app reads those as proposals.
import { and, asc, eq, inArray, isNull, ne } from "drizzle-orm";
import type { ProgramRecord } from "@topset/schema/programSync.ts";
import { programs, programVersions } from "../db/programs.ts";
import { sessionOverrides } from "../db/sessionOverrides.ts";
import type { Caller, Deps } from "./caller.ts";
import { toProgram, toVersion } from "./programs.ts";
import { toSessionOverride } from "./sessionOverrides.ts";

/** Three queries whatever the count: programs, then their versions, then their overrides. */
export async function listPrograms(deps: Deps, caller: Caller): Promise<ProgramRecord[]> {
  const rows = await deps.db
    .select()
    .from(programs)
    .where(and(eq(programs.athleteId, caller.athleteId), ne(programs.status, "draft"), isNull(programs.deletedAt)))
    .orderBy(asc(programs.createdAt), asc(programs.id));
  const ids = rows.map((row) => row.id);
  if (ids.length === 0) {
    return [];
  }
  const [versions, overrides] = await Promise.all([
    deps.db
      .select()
      .from(programVersions)
      .where(and(eq(programVersions.athleteId, caller.athleteId), inArray(programVersions.programId, ids)))
      .orderBy(asc(programVersions.number)),
    deps.db
      .select()
      .from(sessionOverrides)
      .where(and(eq(sessionOverrides.athleteId, caller.athleteId), inArray(sessionOverrides.programId, ids)))
      .orderBy(asc(sessionOverrides.createdAt), asc(sessionOverrides.id)),
  ]);
  return rows.flatMap((row) => {
    const own = versions.filter((version) => version.programId === row.id).map(toVersion);
    if (own.length === 0) {
      return [];
    }
    const overridesOf = overrides.filter((override) => override.programId === row.id).map(toSessionOverride);
    return [{ program: toProgram(row), versions: own, overrides: overridesOf }];
  });
}
