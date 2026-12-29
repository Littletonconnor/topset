// Lifters who know each other through someone, for the tests of a friend's
// friends and of asking them.
import { FriendPage } from "@topset/schema/friendPage.ts";
import { DEFAULT_SHARING } from "@topset/schema/friends.ts";
import { FriendsTab } from "@topset/schema/friendsTab.ts";
import { AthleteID } from "@topset/schema/ids.ts";
import { userCaller } from "../src/services/caller.ts";
import type { Caller, Deps } from "../src/services/caller.ts";
import { isFailure } from "../src/services/failures.ts";
import type { Failure } from "../src/services/failures.ts";
import { acceptFriendInvite, getFriendLink } from "../src/services/friendLinks.ts";
import { friendPage, friendsTab } from "../src/services/friendReads.ts";
import { putFriendSharing } from "../src/services/friendships.ts";
import { newId } from "../src/services/ids.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";

/** A fresh lifter whose app has told them friends of friends can find them, unless `told` says otherwise. */
export async function lifter(deps: Deps, name: string, told: boolean | null = true) {
  const id = newId("ath", AthleteID);
  await seedWeek3(deps, { id, name });
  const caller = userCaller(id);
  if (told !== null) {
    await putFriendSharing(deps, caller, { ...DEFAULT_SHARING, friends_of_friends: told });
  }
  return caller;
}

export async function befriend(deps: Deps, a: Caller, b: Caller) {
  const { code } = await getFriendLink(deps, b);
  const added = await acceptFriendInvite(deps, a, code);
  if (isFailure(added)) {
    throw new Error(added.error.message);
  }
}

/** Ana and Cal both know Mia, and don't know each other. */
export async function circle(deps: Deps) {
  const [ana, mia, cal] = await Promise.all([lifter(deps, "Ana"), lifter(deps, "Mia"), lifter(deps, "Cal")]);
  await befriend(deps, ana, mia);
  await befriend(deps, cal, mia);
  return { ana, mia, cal };
}

export async function friendsOn(deps: Deps, reader: Caller, friend: Caller) {
  return FriendPage.parse(await friendPage(deps, reader, friend.athleteId)).friends;
}

/** How many friends the page says they have, and how many of them it lists. */
export async function countOn(deps: Deps, reader: Caller, friend: Caller) {
  const page = FriendPage.parse(await friendPage(deps, reader, friend.athleteId));
  return { count: page.friends_count, listed: page.friends?.length ?? null };
}

export const standings = async (deps: Deps, reader: Caller, friend: Caller) =>
  (await friendsOn(deps, reader, friend))?.map((each) => [each.display_name, each.standing]) ?? null;

export const asksOf = async (deps: Deps, reader: Caller) => FriendsTab.parse(await friendsTab(deps, reader)).asks;
export const codeOf = (refused: Failure | null) => refused?.error.code ?? null;
