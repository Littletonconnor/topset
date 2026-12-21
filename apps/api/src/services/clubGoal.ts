// Setting a running club's goal for this month and renaming it (RFC 0030,
// part 10): the club's maker, or the member who joined first once the maker leaves.
import { eq } from "drizzle-orm";
import type { ClubGoal, ClubRename } from "@topset/schema/clubs.ts";
import type { ClubID } from "@topset/schema/ids.ts";
import { clubMembers, clubMonths, clubs } from "../db/clubs.ts";
import type { Caller, Deps } from "./caller.ts";
import { noClub, todayOf } from "./clubActions.ts";
import { goalSetter } from "./clubReads.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { writeMeta } from "./rows.ts";

/** Sets this month's goal, kept with the club's maker. Only the one who sets goals may. */
export async function setClubGoal(
  deps: Deps,
  caller: Caller,
  set: { id: ClubID; goal: ClubGoal },
): Promise<Failure | null> {
  const [club] = await deps.db.select().from(clubs).where(eq(clubs.id, set.id));
  const members = await deps.db.select().from(clubMembers).where(eq(clubMembers.clubId, set.id));
  if (club === undefined || !members.some((m) => m.athleteId === caller.athleteId && m.state === "joined")) {
    return noClub();
  }
  if (goalSetter({ members }, club) !== caller.athleteId) {
    return failure("not_allowed", { message: "The group's maker sets its goal.", fix: "Ask them to change it." });
  }
  const month = (await todayOf(deps, caller)).slice(0, 7);
  const meta = writeMeta(caller, deps.now());
  await deps.db
    .insert(clubMonths)
    .values({ ...meta, athleteId: club.athleteId, clubId: club.id, month, goalM: set.goal.goal_m })
    .onConflictDoUpdate({
      target: [clubMonths.athleteId, clubMonths.clubId, clubMonths.month],
      set: { goalM: set.goal.goal_m, updatedAt: meta.updatedAt, updatedBy: meta.updatedBy },
    });
  return null;
}

/** Renames the club. Only the one who runs it may. */
export async function renameClub(
  deps: Deps,
  caller: Caller,
  set: { id: ClubID; rename: ClubRename },
): Promise<Failure | null> {
  const [club] = await deps.db.select().from(clubs).where(eq(clubs.id, set.id));
  const members = await deps.db.select().from(clubMembers).where(eq(clubMembers.clubId, set.id));
  if (club === undefined || !members.some((m) => m.athleteId === caller.athleteId && m.state === "joined")) {
    return noClub();
  }
  if (goalSetter({ members }, club) !== caller.athleteId) {
    return failure("not_allowed", { message: "The group's maker names it.", fix: "Ask them to rename it." });
  }
  await deps.db.update(clubs).set({ name: set.rename.name, updatedAt: deps.now() }).where(eq(clubs.id, set.id));
  return null;
}
