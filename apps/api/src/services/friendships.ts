// Friendships once made: who the caller's friends are,
// what each shares, and remove, block and report. Removing is quiet and both
// ways; a block also stops either side adding the other again, and is never
// announced. A report goes to Topset's developer and blocks too.
import { and, eq, inArray, or } from "drizzle-orm";
import { DEFAULT_SHARING } from "@topset/schema/friends.ts";
import type { FriendReportSpec, FriendSharing } from "@topset/schema/friends.ts";
import type { AthleteID } from "@topset/schema/ids.ts";
import { cheers, friendBlocks, friendReports, friendRequests, friendSharing, friendships } from "../db/friends.ts";
import type { Caller, Deps } from "./caller.ts";
import { writeMeta } from "./rows.ts";

/** The caller's friends, oldest friendship first. */
export async function friendIdsOf(deps: Deps, caller: Caller): Promise<AthleteID[]> {
  const rows = await deps.db
    .select({ id: friendships.friendId })
    .from(friendships)
    .where(eq(friendships.athleteId, caller.athleteId))
    .orderBy(friendships.createdAt);
  return rows.map((row) => row.id);
}

export async function areFriends(deps: Deps, caller: Caller, other: AthleteID): Promise<boolean> {
  const [row] = await deps.db
    .select({ id: friendships.friendId })
    .from(friendships)
    .where(and(eq(friendships.athleteId, caller.athleteId), eq(friendships.friendId, other)));
  return row !== undefined;
}

/** Whether the caller blocked the other lifter, or the other blocked the caller. */
export async function isBlockedBetween(deps: Deps, caller: Caller, other: AthleteID): Promise<boolean> {
  const [a, b] = [caller.athleteId, other];
  const [row] = await deps.db
    .select({ id: friendBlocks.athleteId })
    .from(friendBlocks)
    .where(
      or(
        and(eq(friendBlocks.athleteId, a), eq(friendBlocks.blockedId, b)),
        and(eq(friendBlocks.athleteId, b), eq(friendBlocks.blockedId, a)),
      ),
    )
    .limit(1);
  return row !== undefined;
}

/** Ends the friendship both ways, with the cheers each gave the other. Removing a stranger does nothing. */
export async function removeFriend(deps: Deps, caller: Caller, other: AthleteID): Promise<void> {
  const me = caller.athleteId;
  await deps.db.transaction(async (tx) => {
    await tx
      .delete(friendships)
      .where(
        or(
          and(eq(friendships.athleteId, me), eq(friendships.friendId, other)),
          and(eq(friendships.athleteId, other), eq(friendships.friendId, me)),
        ),
      );
    await tx
      .delete(cheers)
      .where(
        or(
          and(eq(cheers.athleteId, me), eq(cheers.ownerId, other)),
          and(eq(cheers.athleteId, other), eq(cheers.ownerId, me)),
        ),
      );
  });
}

/** Forgets that either asked the other to be friends. */
export async function forgetAsks(db: Pick<Deps["db"], "delete">, a: AthleteID, b: AthleteID): Promise<void> {
  await db
    .delete(friendRequests)
    .where(
      or(
        and(eq(friendRequests.athleteId, a), eq(friendRequests.askedId, b)),
        and(eq(friendRequests.athleteId, b), eq(friendRequests.askedId, a)),
      ),
    );
}

/** Removes the friend and stops either side adding the other again. */
export async function blockFriend(deps: Deps, caller: Caller, other: AthleteID): Promise<void> {
  await removeFriend(deps, caller, other);
  await forgetAsks(deps.db, caller.athleteId, other);
  await deps.db
    .insert(friendBlocks)
    .values({ ...writeMeta(caller, deps.now()), blockedId: other })
    .onConflictDoNothing();
}

/** Stores the report for Topset's developer, then blocks. Sending the same report id again stores nothing new. */
export async function reportFriend(
  deps: Deps,
  caller: Caller,
  report: { other: AthleteID; spec: FriendReportSpec },
): Promise<void> {
  await deps.db
    .insert(friendReports)
    .values({
      ...writeMeta(caller, deps.now()),
      id: report.spec.id,
      reportedId: report.other,
      reason: report.spec.reason,
    })
    .onConflictDoNothing();
  await blockFriend(deps, caller, report.other);
}

const switchesOf = (row: Omit<FriendSharing, "friends_of_friends">): FriendSharing => ({
  days: row.days,
  workouts: row.workouts,
  strength: row.strength,
  weights: row.weights,
});

/** A stored row as the app reads it: the friends of friends switch is missing until the lifter was told of it. */
const sharingIn = (row: typeof friendSharing.$inferSelect): FriendSharing =>
  row.friendsOfFriends === null ? switchesOf(row) : { ...switchesOf(row), friends_of_friends: row.friendsOfFriends };

/**
 * What the caller and each of the given lifters share with friends; a lifter
 * who never changed a switch shares the defaults. Callers pass only the
 * caller's friends: the switches say what a friend may see.
 */
export async function sharingOf(
  deps: Deps,
  caller: Caller,
  others: readonly AthleteID[],
): Promise<Map<AthleteID, FriendSharing>> {
  const ids = [caller.athleteId, ...others];
  const rows =
    ids.length === 0
      ? []
      : await deps.db
          .select()
          .from(friendSharing)
          .where(inArray(friendSharing.athleteId, [...ids]));
  const found = new Map(rows.map((row) => [row.athleteId, sharingIn(row)]));
  return new Map(ids.map((id) => [id, found.get(id) ?? DEFAULT_SHARING]));
}

export async function getFriendSharing(deps: Deps, caller: Caller): Promise<FriendSharing> {
  return (await sharingOf(deps, caller, [])).get(caller.athleteId) ?? DEFAULT_SHARING;
}

/** Stores the switches. One an older app doesn't know keeps what it was. */
export async function putFriendSharing(deps: Deps, caller: Caller, sharing: FriendSharing): Promise<void> {
  const meta = writeMeta(caller, deps.now());
  const known = sharing.friends_of_friends;
  const switches = { ...switchesOf(sharing), ...(known === undefined ? {} : { friendsOfFriends: known }) };
  await deps.db
    .insert(friendSharing)
    .values({ ...meta, ...switches })
    .onConflictDoUpdate({
      target: friendSharing.athleteId,
      set: { ...switches, updatedAt: meta.updatedAt, updatedBy: meta.updatedBy },
    });
}
