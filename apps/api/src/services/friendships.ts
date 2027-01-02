// Friendships once made: who the caller's friends are,
// what each shares, and remove, which is quiet and both ways. Block and report
// are in friendBlocking.ts.
import { and, eq, inArray, or } from "drizzle-orm";
import { DEFAULT_SHARING } from "@topset/schema/friends.ts";
import type { FriendSharing } from "@topset/schema/friends.ts";
import type { AthleteID } from "@topset/schema/ids.ts";
import { cheers, friendRequests, friendSharing, friendships } from "../db/friends.ts";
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

const switchesOf = (row: Omit<FriendSharing, "friends_of_friends" | "listed">): FriendSharing => ({
  days: row.days,
  workouts: row.workouts,
  strength: row.strength,
  weights: row.weights,
});

/** A stored row as the app reads it: a switch for who finds the lifter is missing until they were told of it. */
const sharingIn = (row: typeof friendSharing.$inferSelect): FriendSharing => ({
  ...switchesOf(row),
  ...(row.friendsOfFriends === null ? {} : { friends_of_friends: row.friendsOfFriends }),
  ...(row.listed === null ? {} : { listed: row.listed }),
});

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
  const { friends_of_friends: known, listed } = sharing;
  const switches = {
    ...switchesOf(sharing),
    ...(known === undefined ? {} : { friendsOfFriends: known }),
    ...(listed === undefined ? {} : { listed }),
  };
  await deps.db
    .insert(friendSharing)
    .values({ ...meta, ...switches })
    .onConflictDoUpdate({
      target: friendSharing.athleteId,
      set: { ...switches, updatedAt: meta.updatedAt, updatedBy: meta.updatedBy },
    });
}
