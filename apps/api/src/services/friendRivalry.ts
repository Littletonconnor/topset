// The record between two lifters, read from stored results: only challenges
// with just the two of them in it count, never one with several friends.
import { and, eq, inArray } from "drizzle-orm";
import type { HeadToHead, TrophyCount } from "@topset/schema/challengeParts.ts";
import type { AthleteID } from "@topset/schema/ids.ts";
import { headToHead } from "@topset/training/headToHead.ts";
import { challengeResults } from "../db/challengeResults.ts";
import { challengeMembers, challenges } from "../db/challenges.ts";
import { monthsWon, withMonths } from "./automaticTrophies.ts";
import type { Caller, Deps } from "./caller.ts";
import { trophyCase } from "./friendChallengeResults.ts";

/** A friend's trophy case and the caller's record against them in every challenge one of them won, between just the two. */
export async function rivalryWith(
  deps: Deps,
  caller: Caller,
  friendId: AthleteID,
): Promise<{ record: HeadToHead; trophies: TrophyCount[] }> {
  const shared = deps.db
    .select({ id: challengeMembers.challengeId })
    .from(challengeMembers)
    .innerJoin(challenges, eq(challenges.id, challengeMembers.challengeId))
    .where(and(eq(challengeMembers.athleteId, friendId), eq(challenges.several, false)));
  const [theirs, mine, months] = await Promise.all([
    deps.db.select().from(challengeResults).where(eq(challengeResults.athleteId, friendId)),
    deps.db
      .select()
      .from(challengeResults)
      .where(and(eq(challengeResults.athleteId, caller.athleteId), inArray(challengeResults.challengeId, shared))),
    monthsWon(deps, caller, [friendId]),
  ]);
  return { record: headToHead(mine), trophies: withMonths(trophyCase(theirs), months, friendId) };
}
