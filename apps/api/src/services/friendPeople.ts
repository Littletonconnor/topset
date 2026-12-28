// The reader and their friends, each with their training and what they share:
// what the Friends tab, a friend's page and the leaderboard are read from.
import { and, eq, inArray } from "drizzle-orm";
import { DEFAULT_SHARING } from "@topset/schema/friends.ts";
import type { FriendSharing } from "@topset/schema/friends.ts";
import type { AthleteID } from "@topset/schema/ids.ts";
import { friendships } from "../db/friends.ts";
import type { Caller, Deps } from "./caller.ts";
import { loadLifters } from "./friendLoad.ts";
import type { Person } from "./friendStrength.ts";
import { sharingOf } from "./friendships.ts";

async function friendsSince(deps: Deps, caller: Caller, ids: readonly AthleteID[]) {
  const rows =
    ids.length === 0
      ? []
      : await deps.db
          .select({
            id: friendships.friendId,
            at: friendships.createdAt,
            joinedYou: friendships.joinedYou,
            saidYes: friendships.saidYes,
          })
          .from(friendships)
          .where(and(eq(friendships.athleteId, caller.athleteId), inArray(friendships.friendId, [...ids])));
  return new Map(rows.map((row) => [row.id, row]));
}

/** The reader (who sees all of their own) and the given friends, each loaded once. */
export async function peopleOf(
  deps: Deps,
  caller: Caller,
  scope: { friendIds: readonly AthleteID[]; recentDays?: number },
): Promise<Person[]> {
  const { friendIds } = scope;
  const [lifters, sharing, since] = await Promise.all([
    loadLifters(deps, caller, scope),
    sharingOf(deps, caller, friendIds),
    friendsSince(deps, caller, friendIds),
  ]);
  const everything: FriendSharing = { days: true, workouts: true, strength: true, weights: true };
  return lifters.map((lifter) => ({
    lifter,
    me: lifter.id === caller.athleteId,
    shares: lifter.id === caller.athleteId ? everything : (sharing.get(lifter.id) ?? DEFAULT_SHARING),
    since: since.get(lifter.id)?.at ?? null,
    joinedYou: since.get(lifter.id)?.joinedYou ?? false,
    saidYes: since.get(lifter.id)?.saidYes ?? false,
  }));
}
