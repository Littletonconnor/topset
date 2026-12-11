// The proposals get_program shows beside a program: drafts still waiting for
// the lifter, and the last few decided, so an AI knows what it already asked.
import { and, desc, eq, gt, inArray, isNotNull, ne, or } from "drizzle-orm";
import type { ProgramID, VersionID } from "@topset/schema/ids.ts";
import type { GetProgramOutput } from "@topset/schema/mcp/readPlan.ts";
import type { z } from "zod";
import { programVersions } from "../db/programs.ts";
import { proposals } from "../db/proposals.ts";
import type { Caller, Deps } from "./caller.ts";
import { localDate } from "./periods.ts";
import type { ProposalRow } from "./proposals.ts";

type Listed = z.input<typeof GetProgramOutput>["proposals"];

/** How many decided proposals get_program lists. */
export const RECENT_PROPOSALS = 5;

async function versionNumbers(deps: Deps, caller: Caller, rows: readonly ProposalRow[]) {
  const ids = rows.flatMap((row) => [row.baseVersionId, row.resultVersionId]).filter((id) => id !== null);
  if (ids.length === 0) {
    return new Map<VersionID, number>();
  }
  const found = await deps.db
    .select({ id: programVersions.id, number: programVersions.number })
    .from(programVersions)
    .where(and(eq(programVersions.athleteId, caller.athleteId), inArray(programVersions.id, [...new Set(ids)])));
  return new Map(found.map((row) => [row.id, row.number]));
}

export interface ProposalScope {
  readonly programId: ProgramID;
  /** The program's current version: a change drafted against another is stale. */
  readonly versionId: VersionID;
  readonly tz: string;
}

/**
 * Pending drafts for the program, and new-program drafts that would replace
 * it, plus the program's most recently decided proposals. A draft that has
 * expired, or a change drafted against an older version, is no longer pending
 * even before the next write sweeps it, so it is left out.
 */
export async function programProposals(deps: Deps, caller: Caller, scope: ProposalScope): Promise<Listed> {
  const { programId, tz } = scope;
  const forProgram = or(eq(proposals.programId, programId), eq(proposals.kind, "new_program"));
  const live = and(
    gt(proposals.expiresAt, deps.now()),
    or(ne(proposals.kind, "program_change"), eq(proposals.baseVersionId, scope.versionId)),
  );
  const [pending, recent] = await Promise.all([
    deps.db
      .select()
      .from(proposals)
      .where(and(eq(proposals.athleteId, caller.athleteId), eq(proposals.status, "pending"), forProgram, live))
      .orderBy(desc(proposals.createdAt)),
    deps.db
      .select()
      .from(proposals)
      .where(
        and(
          eq(proposals.athleteId, caller.athleteId),
          eq(proposals.programId, programId),
          isNotNull(proposals.decidedAt),
        ),
      )
      .orderBy(desc(proposals.decidedAt))
      .limit(RECENT_PROPOSALS),
  ]);
  const numbers = await versionNumbers(deps, caller, [...pending, ...recent]);
  const numberOf = (id: VersionID | null) => (id === null ? null : (numbers.get(id) ?? null));
  return {
    pending: pending.map((row) => ({
      id: row.id,
      title: row.title,
      author: row.author.name,
      base_version: numberOf(row.baseVersionId),
      created: row.createdAt.toISOString(),
    })),
    recent: recent.map((row) => ({
      id: row.id,
      title: row.title,
      author: row.author.name,
      status: row.status,
      decided: row.decidedAt === null ? null : localDate(row.decidedAt, tz),
      result_version: numberOf(row.resultVersionId),
    })),
  };
}
