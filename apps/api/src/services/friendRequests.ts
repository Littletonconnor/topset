// Asking someone to be friends, and answering someone who asked.
// Nothing about anyone's training is shared until the yes. A no is quiet: the
// one who asked keeps reading that they asked.
import { and, count, eq, gt, isNull } from "drizzle-orm";
import { FRIEND_ASKS_A_DAY } from "@topset/schema/friends.ts";
import type { FriendAsk } from "@topset/schema/friends.ts";
import type { AthleteID } from "@topset/schema/ids.ts";
import { athletes } from "../db/athletes.ts";
import { friendRequests } from "../db/friends.ts";
import type { Caller, Deps } from "./caller.ts";
import { failure, isFailure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { befriend } from "./friendLinks.ts";
import { areFriends } from "./friendships.ts";
import { isFriendOfFriend, mutualFriends } from "./friendsOfFriends.ts";
import { writeMeta } from "./rows.ts";

const DAY_MS = 86_400_000;

/** Everyone waiting for the caller's answer, oldest first. */
async function askers(deps: Deps, caller: Caller) {
  return deps.db
    .select({ id: friendRequests.athleteId, name: athletes.displayName, at: friendRequests.createdAt })
    .from(friendRequests)
    .innerJoin(athletes, and(eq(athletes.id, friendRequests.athleteId), isNull(athletes.deletedAt)))
    .where(and(eq(friendRequests.askedId, caller.athleteId), isNull(friendRequests.declinedAt)))
    .orderBy(friendRequests.createdAt);
}

export async function askerIds(deps: Deps, caller: Caller): Promise<AthleteID[]> {
  return (await askers(deps, caller)).map((row) => row.id);
}

/** Who asked to be the caller's friend, and the friends they share. */
export async function friendAsks(deps: Deps, caller: Caller): Promise<FriendAsk[]> {
  const rows = await askers(deps, caller);
  const mutual = await mutualFriends(deps, caller, { of: rows.map((row) => row.id) });
  return rows.map((row) => ({
    athlete_id: row.id,
    display_name: row.name,
    asked_at: row.at.toISOString(),
    mutual: mutual.get(row.id) ?? [],
  }));
}

/** The name of someone who asked the caller, answered with a no or not at all; null when they never did. */
async function askedBy(deps: Deps, caller: Caller, other: AthleteID): Promise<string | null> {
  const [row] = await deps.db
    .select({ name: athletes.displayName })
    .from(friendRequests)
    .innerJoin(athletes, and(eq(athletes.id, friendRequests.athleteId), isNull(athletes.deletedAt)))
    .where(and(eq(friendRequests.athleteId, other), eq(friendRequests.askedId, caller.athleteId)));
  return row?.name ?? null;
}

async function tooManyToday(deps: Deps, caller: Caller): Promise<Failure | null> {
  const [row] = await deps.db
    .select({ n: count() })
    .from(friendRequests)
    .where(
      and(
        eq(friendRequests.athleteId, caller.athleteId),
        gt(friendRequests.createdAt, new Date(deps.now().getTime() - DAY_MS)),
      ),
    );
  return (row?.n ?? 0) < FRIEND_ASKS_A_DAY
    ? null
    : failure("not_allowed", {
        message: `You can ask ${FRIEND_ASKS_A_DAY} people a day.`,
        fix: "Ask the rest tomorrow, or send them your friend link.",
      });
}

export async function alreadyAsked(deps: Deps, caller: Caller, other: AthleteID): Promise<boolean> {
  const [row] = await deps.db
    .select({ id: friendRequests.askedId })
    .from(friendRequests)
    .where(and(eq(friendRequests.athleteId, caller.athleteId), eq(friendRequests.askedId, other)));
  return row !== undefined;
}

/** Says yes to someone who asked: friends, both ways. */
export async function acceptAsk(deps: Deps, caller: Caller, other: AthleteID): Promise<Failure | null> {
  if (await areFriends(deps, caller, other)) {
    return null;
  }
  const name = await askedBy(deps, caller, other);
  if (name === null) {
    return failure("not_found", { message: "This request is gone.", fix: "Send them your friend link instead." });
  }
  const friend = await befriend(deps, caller, { id: other, name, asked: true });
  return isFailure(friend) ? friend : null;
}

/**
 * Asks someone to be friends, unless `refusal`, read only when there is something to ask, says the caller may not.
 * Someone who asked the caller first is simply told yes.
 */
export async function askLifter(
  deps: Deps,
  caller: Caller,
  { other, refusal }: { readonly other: AthleteID; readonly refusal?: () => Promise<Failure | null> },
): Promise<Failure | null> {
  if ((await askedBy(deps, caller, other)) !== null) {
    return acceptAsk(deps, caller, other);
  }
  if ((await areFriends(deps, caller, other)) || (await alreadyAsked(deps, caller, other))) {
    return null;
  }
  const refused = (await refusal?.()) ?? (await tooManyToday(deps, caller));
  if (refused !== null) {
    return refused;
  }
  await deps.db
    .insert(friendRequests)
    .values({ ...writeMeta(caller, deps.now()), askedId: other })
    .onConflictDoNothing();
  return null;
}

/** Asks a friend's friend, found in a friend's list. */
export const askFriend = async (deps: Deps, caller: Caller, other: AthleteID): Promise<Failure | null> =>
  askLifter(deps, caller, {
    other,
    refusal: async () =>
      (await isFriendOfFriend(deps, caller, other))
        ? null
        : failure("not_found", {
            message: "This lifter isn't in your friends' lists any more.",
            fix: "Send them your friend link instead.",
          }),
  });

/** Says no, quietly. */
export async function declineAsk(deps: Deps, caller: Caller, other: AthleteID): Promise<void> {
  const now = deps.now();
  await deps.db
    .update(friendRequests)
    .set({ declinedAt: now, updatedAt: now, updatedBy: caller.actor })
    .where(
      and(
        eq(friendRequests.athleteId, other),
        eq(friendRequests.askedId, caller.athleteId),
        isNull(friendRequests.declinedAt),
      ),
    );
}
