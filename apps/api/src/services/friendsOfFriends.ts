// A friend's friends: who the caller finds through someone they already know.
// Only a name and a photo leave here, never training, and only for lifters whose
// Friends of friends switch is on. It stays off until their app has told them.
import { and, eq, exists, inArray, isNull, ne, notExists, or } from "drizzle-orm";
import { alias } from "drizzle-orm/pg-core";
import type { AnyPgColumn } from "drizzle-orm/pg-core";
import type { FriendPage } from "@topset/schema/friendPage.ts";
import type { FriendOfFriend } from "@topset/schema/findPeople.ts";
import type { AthleteID } from "@topset/schema/ids.ts";
import { athletes } from "../db/athletes.ts";
import { friendBlocks, friendRequests, friendSharing, friendships } from "../db/friends.ts";
import { profilePhotos } from "../db/profilePhotos.ts";
import type { Caller, Deps } from "./caller.ts";

const known = alias(friendships, "known");
const mine = alias(friendships, "mine");
/** The switches of the friend being looked at, and of each of their friends. Null, or no row, is someone not told yet. */
const owner = alias(friendSharing, "owner");
const theirs = alias(friendSharing, "theirs");

/** The lifter in this column lets friends of friends find them. */
const isFindable = (deps: Deps, lifter: AnyPgColumn | AthleteID) =>
  exists(
    deps.db
      .select({ id: friendSharing.athleteId })
      .from(friendSharing)
      .where(and(eq(friendSharing.athleteId, lifter), eq(friendSharing.friendsOfFriends, true))),
  );

/** Neither the caller nor the lifter in this column blocked the other. */
const isUnblocked = (deps: Deps, caller: Caller, lifter: AnyPgColumn) =>
  notExists(
    deps.db
      .select({ id: friendBlocks.athleteId })
      .from(friendBlocks)
      .where(
        or(
          and(eq(friendBlocks.athleteId, caller.athleteId), eq(friendBlocks.blockedId, lifter)),
          and(eq(friendBlocks.athleteId, lifter), eq(friendBlocks.blockedId, caller.athleteId)),
        ),
      ),
  );

/**
 * For each given lifter, the caller's friends who know them too, A to Z. Leaves out a friend
 * who keeps their own friendships to themselves, and `except`, the friend being looked at.
 */
export async function mutualFriends(
  deps: Deps,
  caller: Caller,
  scope: { readonly of: readonly AthleteID[]; readonly except?: AthleteID },
): Promise<Map<AthleteID, string[]>> {
  if (scope.of.length === 0) {
    return new Map();
  }
  const rows = await deps.db
    .select({ id: known.friendId, name: athletes.displayName })
    .from(known)
    .innerJoin(mine, and(eq(mine.athleteId, caller.athleteId), eq(mine.friendId, known.athleteId)))
    .innerJoin(athletes, eq(athletes.id, known.athleteId))
    .where(
      and(
        inArray(known.friendId, [...scope.of]),
        isFindable(deps, known.athleteId),
        scope.except === undefined ? undefined : ne(known.athleteId, scope.except),
      ),
    )
    .orderBy(athletes.displayName);
  const found = new Map<AthleteID, string[]>();
  for (const { id, name } of rows) {
    found.set(id, [...(found.get(id) ?? []), name]);
  }
  return found;
}

const ORDER = { stranger: 0, asked: 0, friend: 1, me: 2 } as const;

/** People to ask first, the ones the caller shares most friends with on top; then friends; then the caller. */
const byStanding = (a: FriendOfFriend, b: FriendOfFriend): number =>
  ORDER[a.standing] - ORDER[b.standing] ||
  b.mutual.length - a.mutual.length ||
  a.display_name.localeCompare(b.display_name);

/** A friend's friends as their page shows them: `friends` holds only people who have been told, `friends_count` everyone but those who said no. */
type Circle = Pick<FriendPage, "friends" | "friends_count">;

/**
 * The friends of the caller's friend, and how many there are. Both are null once that friend turned it off; before
 * they have been told, there is only the number, which names nobody. Callers check the friendship first.
 */
export async function friendsOfFriend(deps: Deps, caller: Caller, friendId: AthleteID): Promise<Circle> {
  const me = caller.athleteId;
  const rows = await deps.db
    .select({
      id: known.friendId,
      name: athletes.displayName,
      photo: profilePhotos.version,
      isFriend: mine.friendId,
      isAsked: friendRequests.askedId,
      ownerTold: owner.friendsOfFriends,
      isTold: theirs.friendsOfFriends,
    })
    .from(known)
    .innerJoin(athletes, and(eq(athletes.id, known.friendId), isNull(athletes.deletedAt)))
    .leftJoin(profilePhotos, eq(profilePhotos.athleteId, known.friendId))
    .leftJoin(mine, and(eq(mine.athleteId, me), eq(mine.friendId, known.friendId)))
    .leftJoin(friendRequests, and(eq(friendRequests.athleteId, me), eq(friendRequests.askedId, known.friendId)))
    .leftJoin(owner, eq(owner.athleteId, known.athleteId))
    .leftJoin(theirs, eq(theirs.athleteId, known.friendId))
    .where(
      and(
        eq(known.athleteId, friendId),
        or(isNull(owner.friendsOfFriends), owner.friendsOfFriends),
        or(
          eq(known.friendId, me),
          and(or(isNull(theirs.friendsOfFriends), theirs.friendsOfFriends), isUnblocked(deps, caller, known.friendId)),
        ),
      ),
    );
  // The caller is always one of them until the friend turns it off.
  if (rows.length === 0) {
    return { friends: null, friends_count: null };
  }
  if (rows[0]?.ownerTold !== true) {
    return { friends: null, friends_count: rows.length };
  }
  const listed = rows.filter((row) => row.id === me || row.isTold === true);
  const strangers = listed.filter((row) => row.id !== me && row.isFriend === null).map((row) => row.id);
  const mutual = await mutualFriends(deps, caller, { of: strangers, except: friendId });
  const standingOf = (row: (typeof rows)[number]): FriendOfFriend["standing"] => {
    if (row.id === me) {
      return "me";
    }
    if (row.isFriend !== null) {
      return "friend";
    }
    return row.isAsked === null ? "stranger" : "asked";
  };
  const friends = listed
    .map((row) => ({
      athlete_id: row.id,
      display_name: row.name,
      standing: standingOf(row),
      photo: row.photo,
      mutual: mutual.get(row.id) ?? [],
    }))
    .toSorted(byStanding);
  return { friends, friends_count: rows.length };
}

/** Whether the caller can find this lifter in some friend's list. */
export async function isFriendOfFriend(deps: Deps, caller: Caller, other: AthleteID): Promise<boolean> {
  const [row] = await deps.db
    .select({ id: known.friendId })
    .from(known)
    .innerJoin(mine, and(eq(mine.athleteId, caller.athleteId), eq(mine.friendId, known.athleteId)))
    .innerJoin(athletes, and(eq(athletes.id, known.friendId), isNull(athletes.deletedAt)))
    .where(
      and(
        eq(known.friendId, other),
        ne(known.friendId, caller.athleteId),
        isFindable(deps, known.athleteId),
        isFindable(deps, other),
        isUnblocked(deps, caller, known.friendId),
      ),
    )
    .limit(1);
  return row !== undefined;
}
