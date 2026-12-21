// Ending running clubs (RFC 0030, part 10): the maker deletes one, the last
// member leaves, or nobody runs in it for three months.
import { and, eq, inArray } from "drizzle-orm";
import type { ClubID } from "@topset/schema/ids.ts";
import { clubMembers, clubMonths, clubs } from "../db/clubs.ts";
import type { Caller, Deps } from "./caller.ts";
import { membership, mineOnly, noClub, todayOf } from "./clubActions.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";

/**
 * Removes clubs, their members and their months: nobody can open them again.
 * The caller is whoever ended them: the maker deleting, the last member
 * leaving, or a member whose load found the club quiet for 3 months.
 */
export async function endClubs(deps: Deps, caller: Caller, ids: readonly ClubID[]): Promise<void> {
  if (ids.length === 0) {
    return;
  }
  await deps.db.transaction(async (tx) => {
    // Only clubs the caller belongs to (or left): nobody ends someone else's club.
    const mine = await tx
      .select({ id: clubMembers.clubId })
      .from(clubMembers)
      .where(and(eq(clubMembers.athleteId, caller.athleteId), inArray(clubMembers.clubId, [...ids])));
    const ending = mine.map((row) => row.id);
    if (ending.length === 0) {
      return;
    }
    await tx.delete(clubMonths).where(inArray(clubMonths.clubId, ending));
    await tx.delete(clubMembers).where(inArray(clubMembers.clubId, ending));
    await tx.delete(clubs).where(inArray(clubs.id, ending));
  });
}

/** Ends the club for everyone. Only its maker, while still in it. */
export async function deleteClub(deps: Deps, caller: Caller, id: ClubID): Promise<Failure | null> {
  const mine = await membership(deps, caller, id);
  if (mine?.state !== "joined") {
    return noClub();
  }
  const [club] = await deps.db.select({ maker: clubs.athleteId }).from(clubs).where(eq(clubs.id, id));
  if (club?.maker !== caller.athleteId) {
    return failure("not_allowed", {
      message: "Only the group's maker can delete it.",
      fix: "Leave the group instead.",
    });
  }
  await endClubs(deps, caller, [id]);
  return null;
}

/** Leaves; what the caller ran this month still counts. The last member leaving ends the club. Leaving twice changes nothing. */
export async function leaveClub(deps: Deps, caller: Caller, id: ClubID): Promise<Failure | null> {
  const mine = await membership(deps, caller, id);
  if (mine === null || mine.state === "declined") {
    return noClub();
  }
  if (mine.state === "joined") {
    const today = await todayOf(deps, caller);
    await deps.db
      .update(clubMembers)
      .set({ state: "left", leftOn: today, updatedAt: deps.now() })
      .where(mineOnly(caller, id));
    const [left] = await deps.db
      .select({ id: clubMembers.athleteId })
      .from(clubMembers)
      .where(and(eq(clubMembers.clubId, id), eq(clubMembers.state, "joined")))
      .limit(1);
    if (left === undefined) {
      await endClubs(deps, caller, [id]);
    }
  }
  return null;
}
