// DELETE /v1/programs/:id: the lifter deletes a program on the phone.
import { and, eq, isNull, ne, sql } from "drizzle-orm";
import type { ProgramID } from "@topset/schema/ids.ts";
import { programs } from "../db/programs.ts";
import { proposals } from "../db/proposals.ts";
import type { Caller, Deps } from "./caller.ts";

/**
 * Deletes one of the caller's programs: it leaves every list and read, an AI
 * draft against it goes stale, and workouts logged on it stay. False when
 * there is no such program, or it is an AI's draft.
 */
export async function deleteProgram(deps: Deps, caller: Caller, id: ProgramID): Promise<boolean> {
  const now = deps.now();
  return deps.db.transaction(async (tx) => {
    const deleted = await tx
      .update(programs)
      .set({ deletedAt: now, updatedAt: now, updatedBy: caller.actor, rev: sql`${programs.rev} + 1` })
      .where(
        and(
          eq(programs.athleteId, caller.athleteId),
          eq(programs.id, id),
          ne(programs.status, "draft"),
          isNull(programs.deletedAt),
        ),
      )
      .returning({ id: programs.id });
    if (deleted.length === 0) {
      return false;
    }
    // A change drafted against the program has nothing left to change.
    await tx
      .update(proposals)
      .set({ status: "stale", decidedAt: now, updatedAt: now, rev: sql`${proposals.rev} + 1` })
      .where(
        and(
          eq(proposals.athleteId, caller.athleteId),
          eq(proposals.programId, id),
          eq(proposals.status, "pending"),
          ne(proposals.kind, "new_program"),
        ),
      );
    return true;
  });
}
