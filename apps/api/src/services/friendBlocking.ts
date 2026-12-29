// Blocking someone, taking it back, and reporting them. A block ends the
// friendship, stops either side adding the other, and takes the one who made it
// out of the challenges with several friends they are both in, which go on
// without them. It is never announced. Taking it back lets either add the other
// again, and brings nothing back by itself. A report goes to Topset's developer
// and blocks too.
import { and, eq, inArray, isNull } from "drizzle-orm";
import { alias } from "drizzle-orm/pg-core";
import type { FriendReportSpec } from "@topset/schema/friends.ts";
import type { AthleteID } from "@topset/schema/ids.ts";
import { challengeMembers, challenges } from "../db/challenges.ts";
import { friendBlocks, friendReports } from "../db/friends.ts";
import type { Caller, Deps } from "./caller.ts";
import { declineChallenge, leaveChallenge } from "./friendChallengeAnswers.ts";
import { forgetAsks, removeFriend } from "./friendships.ts";
import { writeMeta } from "./rows.ts";

const theirs = alias(challengeMembers, "theirs");

/** Leaves every open challenge with several friends that the other is in or asked to, and turns down those still asking. */
async function leaveShared(deps: Deps, caller: Caller, other: AthleteID): Promise<void> {
  const shared = await deps.db
    .select({ id: challenges.id, state: challengeMembers.state })
    .from(challengeMembers)
    .innerJoin(challenges, eq(challenges.id, challengeMembers.challengeId))
    .innerJoin(theirs, and(eq(theirs.challengeId, challenges.id), eq(theirs.athleteId, other)))
    .where(
      and(
        eq(challengeMembers.athleteId, caller.athleteId),
        inArray(challengeMembers.state, ["joined", "invited"]),
        inArray(theirs.state, ["joined", "invited"]),
        eq(challenges.several, true),
        isNull(challenges.pausedBy),
      ),
    );
  // One that has ended refuses, and keeps its result.
  await Promise.all(
    shared.map(async ({ id, state }) =>
      state === "invited" ? declineChallenge(deps, caller, id) : leaveChallenge(deps, caller, id),
    ),
  );
}

/** Removes the friend and keeps the two apart until the caller takes it back. */
export async function blockFriend(deps: Deps, caller: Caller, other: AthleteID): Promise<void> {
  await removeFriend(deps, caller, other);
  await forgetAsks(deps.db, caller.athleteId, other);
  await deps.db
    .insert(friendBlocks)
    .values({ ...writeMeta(caller, deps.now()), blockedId: other })
    .onConflictDoNothing();
  await leaveShared(deps, caller, other);
}

/** Takes back the caller's own block. One the other lifter made stays, unannounced. */
export async function unblockFriend(deps: Deps, caller: Caller, other: AthleteID): Promise<void> {
  await deps.db
    .delete(friendBlocks)
    .where(and(eq(friendBlocks.athleteId, caller.athleteId), eq(friendBlocks.blockedId, other)));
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
