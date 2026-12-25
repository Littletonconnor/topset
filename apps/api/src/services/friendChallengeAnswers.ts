// Answering a challenge: accept, decline silently, pause once for illness or
// injury (which ends it with no result), and leave a league, a goal or one
// with several friends. The first yes to one that starts now moves its start to
// the day it was accepted, unless the lifter picked its dates, and fixes a duel's starts.
import { and, eq, ne } from "drizzle-orm";
import type { ChallengeID } from "@topset/schema/ids.ts";
import { daysBetween } from "@topset/training/weeks.ts";
import { challengeMembers, challenges } from "../db/challenges.ts";
import type { Caller, Deps } from "./caller.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { firstDay, lastDay } from "./friendChallengeDates.ts";
import { betweenTwo, rivalKind } from "./friendChallengePast.ts";
import { LEAGUES_MAX, alreadyRunning, leaguesOf, todayOf } from "./friendChallengeRunning.ts";
import { fixStarts } from "./friendFixStarts.ts";
import type { Starting } from "./friendFixStarts.ts";

const noChallenge = (): Failure =>
  failure("not_found", { message: "You're not in this challenge.", fix: "Pull to refresh your challenges." });
const refused = (message: string, fix: string): Failure => failure("not_allowed", { message, fix });

async function membership(deps: Deps, caller: Caller, id: ChallengeID) {
  const [row] = await deps.db
    .select()
    .from(challengeMembers)
    .innerJoin(challenges, eq(challenges.id, challengeMembers.challengeId))
    .where(and(eq(challengeMembers.athleteId, caller.athleteId), eq(challengeMembers.challengeId, id)));
  if (row === undefined) {
    return null;
  }
  const others = await deps.db
    .select()
    .from(challengeMembers)
    .where(and(eq(challengeMembers.challengeId, id), ne(challengeMembers.athleteId, caller.athleteId)));
  return { member: row.challenge_members, challenge: row.challenges, others };
}

const mineOnly = (caller: Caller, id: ChallengeID) =>
  and(eq(challengeMembers.athleteId, caller.athleteId), eq(challengeMembers.challengeId, id));

type Found = NonNullable<Awaited<ReturnType<typeof membership>>>;

/** Why the invite can't be accepted now, or null. */
async function acceptProblem(deps: Deps, caller: Caller, found: Found & { today: string }): Promise<Failure | null> {
  const { challenge, today, others } = found;
  if (challenge.invitedUntil <= deps.now() || challenge.pausedBy !== null || challenge.endsOn < today) {
    return refused("This invite ran out.", "Start a new challenge with them.");
  }
  const asked = {
    friends: others.map((m) => m.athleteId),
    kind: challenge.kind,
    except: challenge.id,
    span: { from: challenge.startsOn, to: challenge.endsOn },
  };
  if (rivalKind(challenge) && (await alreadyRunning(deps, caller, asked))) {
    return refused("You already have one of these on those days.", "Finish it first.");
  }
  if (challenge.kind === "league" && (await leaguesOf(deps, caller)) >= LEAGUES_MAX) {
    return refused(`You're in ${LEAGUES_MAX} races already.`, "Leave one to join this one.");
  }
  return null;
}

/** When it starts with this yes, and whose starts are fixed with the caller's: nobody's once two are in it. */
function startOf({ challenge, others }: Found, today: string): Starting {
  const joined = others.filter((m) => m.state === "joined").map((m) => m.athleteId);
  if (joined.length > 1) {
    return { challenge, startsOn: challenge.startsOn, others: [] };
  }
  const { starts } = challenge;
  const late = rivalKind(challenge) && challenge.startsOn < today;
  const startsOn = late && starts !== "dates" ? firstDay(challenge.kind, starts, today) : challenge.startsOn;
  return { challenge, startsOn, others: joined };
}

/**
 * Joins. Accepting twice changes nothing. The first yes starts it: a late
 * start moves to today, or to the next Monday, but picked dates stay. Whoever says yes to several
 * friends after that joins what is already under way.
 */
export async function acceptChallenge(deps: Deps, caller: Caller, id: ChallengeID): Promise<Failure | null> {
  const found = await membership(deps, caller, id);
  if (found === null || found.member.state === "declined") {
    return noChallenge();
  }
  if (found.member.state !== "invited") {
    return null;
  }
  const { challenge } = found;
  const today = await todayOf(deps, caller);
  const problem = await acceptProblem(deps, caller, { ...found, today });
  if (problem !== null) {
    return problem;
  }
  const starting = startOf(found, today);
  const { startsOn } = starting;
  const notFixed = await fixStarts(deps, caller, starting);
  if (notFixed !== null) {
    return notFixed;
  }
  if (startsOn !== challenge.startsOn) {
    const weeks = Math.round((daysBetween(challenge.startsOn, challenge.endsOn) + 1) / 7);
    await deps.db
      .update(challenges)
      .set({ startsOn, endsOn: lastDay(challenge.kind, startsOn, weeks) })
      .where(eq(challenges.id, id));
  }
  await deps.db
    .update(challengeMembers)
    .set({ state: "joined", joinedAt: deps.now(), updatedAt: deps.now() })
    .where(mineOnly(caller, id));
  return null;
}

/** Says no; the friend is not told. */
export async function declineChallenge(deps: Deps, caller: Caller, id: ChallengeID): Promise<Failure | null> {
  const found = await membership(deps, caller, id);
  if (found === null) {
    return noChallenge();
  }
  if (found.member.state === "invited") {
    await deps.db
      .update(challengeMembers)
      .set({ state: "declined", updatedAt: deps.now() })
      .where(mineOnly(caller, id));
  }
  return null;
}

const end = async (deps: Deps, caller: Caller, id: ChallengeID) =>
  deps.db.update(challenges).set({ pausedBy: caller.athleteId, updatedAt: deps.now() }).where(eq(challenges.id, id));

/** Ends the challenge for everyone with no result, once. */
export async function pauseChallenge(deps: Deps, caller: Caller, id: ChallengeID): Promise<Failure | null> {
  const found = await membership(deps, caller, id);
  if (found?.member.state !== "joined") {
    return noChallenge();
  }
  if (found.challenge.several) {
    return refused("A challenge with several friends goes on without you.", "Leave it instead.");
  }
  if (found.challenge.pausedBy !== null || found.challenge.endsOn < (await todayOf(deps, caller))) {
    return refused("This challenge has already ended.", "Start a rematch when you're ready.");
  }
  await end(deps, caller, id);
  await deps.db.update(challengeMembers).set({ paused: true }).where(mineOnly(caller, id));
  return null;
}

/**
 * Leaves a league or a goal, whose points so far count to Sunday, or a
 * challenge with several friends, which goes on without the lifter and ends
 * when nobody is left in it. Leaving twice changes nothing.
 */
export async function leaveChallenge(deps: Deps, caller: Caller, id: ChallengeID): Promise<Failure | null> {
  const found = await membership(deps, caller, id);
  if (found === null || found.member.state === "declined") {
    return noChallenge();
  }
  if (betweenTwo(found.challenge)) {
    return refused("A week or a duel can be paused, not left.", "Pause it for illness or injury.");
  }
  if (found.member.state === "left") {
    return null;
  }
  const leftOn = await todayOf(deps, caller);
  if (found.challenge.several && found.challenge.endsOn < leftOn) {
    return refused("This challenge has already ended.", "See how it went on Friends.");
  }
  await deps.db
    .update(challengeMembers)
    .set({ state: "left", leftOn, updatedAt: deps.now() })
    .where(mineOnly(caller, id));
  if (found.challenge.several && !found.others.some((m) => m.state === "joined")) {
    await end(deps, caller, id);
  }
  return null;
}
