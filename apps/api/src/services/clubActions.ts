// Making, joining and leaving running clubs (RFC 0030, part 10). A club takes
// up to 30 people and a lifter is in at most 3. Its maker invites their
// friends and any member invites their own.
import { and, eq } from "drizzle-orm";
import type { ClubSpec } from "@topset/schema/clubs.ts";
import type { AthleteID, ClubID } from "@topset/schema/ids.ts";
import { athletes } from "../db/athletes.ts";
import { clubMembers, clubMonths, clubs } from "../db/clubs.ts";
import type { Caller, Deps } from "./caller.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { friendIdsOf } from "./friendships.ts";
import { localDate } from "./periods.ts";
import { writeMeta } from "./rows.ts";

export const CLUB_PEOPLE_MAX = 30;
export const CLUBS_MAX = 3;

export const noClub = (): Failure =>
  failure("not_found", { message: "You're not in this club.", fix: "Pull to refresh your clubs." });
const tooMany = (): Failure =>
  failure("not_allowed", { message: "You're in 3 clubs already.", fix: "Leave one to join another." });

export async function todayOf(deps: Deps, caller: Caller): Promise<string> {
  const [row] = await deps.db.select({ tz: athletes.tz }).from(athletes).where(eq(athletes.id, caller.athleteId));
  return localDate(deps.now(), row?.tz ?? "UTC");
}

async function clubsJoined(deps: Deps, caller: Caller): Promise<number> {
  const rows = await deps.db
    .select({ id: clubMembers.clubId })
    .from(clubMembers)
    .where(and(eq(clubMembers.athleteId, caller.athleteId), eq(clubMembers.state, "joined")));
  return rows.length;
}

async function notFriends(deps: Deps, caller: Caller, ids: readonly AthleteID[]): Promise<Failure | null> {
  const friends = new Set(await friendIdsOf(deps, caller));
  return ids.every((id) => friends.has(id))
    ? null
    : failure("not_found", { message: "Invite only your friends.", fix: "Add them as a friend first." });
}

async function membership(deps: Deps, caller: Caller, id: ClubID) {
  const [row] = await deps.db
    .select()
    .from(clubMembers)
    .where(and(eq(clubMembers.athleteId, caller.athleteId), eq(clubMembers.clubId, id)));
  return row ?? null;
}

/** The row inviting `id` to the club, owned by the one invited. */
function invitation(meta: ReturnType<typeof writeMeta>, club: { id: ClubID; by: AthleteID; on: string }) {
  return (id: AthleteID) => ({
    ...meta,
    athleteId: id,
    clubId: club.id,
    state: "invited" as const,
    invitedBy: club.by,
    invitedOn: club.on,
  });
}

/** Someone who said Not now may be asked once more; someone who left may be asked again. */
const askable = (row: { state: string; inviteCount: number }) =>
  row.state === "left" || (row.state === "declined" && row.inviteCount < 2);

const mineOnly = (caller: Caller, id: ClubID) =>
  and(eq(clubMembers.athleteId, caller.athleteId), eq(clubMembers.clubId, id));

/** Makes the club with the caller in it and invites their friends. Sending the same id again changes nothing. */
export async function makeClub(deps: Deps, caller: Caller, spec: ClubSpec): Promise<Failure | null> {
  const [existing] = await deps.db.select({ owner: clubs.athleteId }).from(clubs).where(eq(clubs.id, spec.id));
  if (existing !== undefined) {
    return existing.owner === caller.athleteId ? null : noClub();
  }
  const friendIds = [...new Set(spec.friend_ids)].filter((id) => id !== caller.athleteId);
  const problem =
    (await notFriends(deps, caller, friendIds)) ?? ((await clubsJoined(deps, caller)) >= CLUBS_MAX ? tooMany() : null);
  if (problem !== null) {
    return problem;
  }
  const meta = writeMeta(caller, deps.now());
  const today = await todayOf(deps, caller);
  await deps.db.transaction(async (tx) => {
    await tx.insert(clubs).values({ ...meta, id: spec.id, name: spec.name });
    await tx
      .insert(clubMembers)
      .values([
        { ...meta, clubId: spec.id, state: "joined", invitedBy: caller.athleteId, joinedOn: today },
        ...friendIds.map(invitation(meta, { id: spec.id, by: caller.athleteId, on: today })),
      ]);
  });
  return null;
}

/** Invites more of the caller's own friends. Someone already invited or in changes nothing. */
export async function inviteToClub(
  deps: Deps,
  caller: Caller,
  invite: { id: ClubID; friendIds: readonly AthleteID[] },
): Promise<Failure | null> {
  const mine = await membership(deps, caller, invite.id);
  if (mine?.state !== "joined") {
    return noClub();
  }
  const problem = await notFriends(deps, caller, invite.friendIds);
  if (problem !== null) {
    return problem;
  }
  const rows = await deps.db.select().from(clubMembers).where(eq(clubMembers.clubId, invite.id));
  const byId = new Map(rows.map((m) => [m.athleteId, m]));
  const inNow = rows.filter((m) => m.state === "invited" || m.state === "joined").length;
  const asked = [...new Set(invite.friendIds)].filter((id) => {
    const row = byId.get(id);
    return row === undefined || askable(row);
  });
  if (asked.length === 0) {
    return null;
  }
  if (inNow + asked.length > CLUB_PEOPLE_MAX) {
    return failure("not_allowed", { message: "A club holds 30 people.", fix: "Invite fewer friends." });
  }
  const meta = writeMeta(caller, deps.now());
  const today = await todayOf(deps, caller);
  const fresh = asked.filter((id) => !byId.has(id));
  const again = asked.filter((id) => byId.has(id));
  await deps.db.transaction(async (tx) => {
    if (fresh.length > 0) {
      await tx
        .insert(clubMembers)
        .values(fresh.map(invitation(meta, { id: invite.id, by: caller.athleteId, on: today })));
    }
    for (const id of again) {
      const row = byId.get(id);
      await tx
        .update(clubMembers)
        .set({
          state: "invited",
          invitedBy: caller.athleteId,
          invitedOn: today,
          inviteCount: row?.state === "declined" ? row.inviteCount + 1 : 1,
          joinedOn: null,
          leftOn: null,
          updatedAt: meta.updatedAt,
        })
        .where(and(eq(clubMembers.athleteId, id), eq(clubMembers.clubId, invite.id)));
    }
  });
  return null;
}

/** Joins a club the caller was invited to. Joining twice changes nothing. */
export async function joinClub(deps: Deps, caller: Caller, id: ClubID): Promise<Failure | null> {
  const mine = await membership(deps, caller, id);
  if (mine === null || (mine.state !== "invited" && mine.state !== "joined")) {
    return noClub();
  }
  if (mine.state === "joined") {
    return null;
  }
  if ((await clubsJoined(deps, caller)) >= CLUBS_MAX) {
    return tooMany();
  }
  const today = await todayOf(deps, caller);
  await deps.db
    .update(clubMembers)
    .set({ state: "joined", joinedOn: today, leftOn: null, updatedAt: deps.now() })
    .where(mineOnly(caller, id));
  return null;
}

/** Says no to an invite; nobody is told. */
export async function declineClub(deps: Deps, caller: Caller, id: ClubID): Promise<Failure | null> {
  const mine = await membership(deps, caller, id);
  if (mine === null) {
    return noClub();
  }
  if (mine.state === "invited") {
    await deps.db.update(clubMembers).set({ state: "declined", updatedAt: deps.now() }).where(mineOnly(caller, id));
  }
  return null;
}

/** Removes a club, its members and its months: nobody can open it again. */
export async function endClub(deps: Deps, id: ClubID): Promise<void> {
  await deps.db.transaction(async (tx) => {
    await tx.delete(clubMonths).where(eq(clubMonths.clubId, id));
    await tx.delete(clubMembers).where(eq(clubMembers.clubId, id));
    await tx.delete(clubs).where(eq(clubs.id, id));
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
    return failure("not_allowed", { message: "Only the club's maker can delete it.", fix: "Leave the club instead." });
  }
  await endClub(deps, id);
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
      await endClub(deps, id);
    }
  }
  return null;
}
