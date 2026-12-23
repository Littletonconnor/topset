// Answering a challenge (RFC 0030, part 6): accept, decline silently, pause
// once for illness or injury (which ends it with no result), and leave a
// league or goal. Accepting a two-person challenge that starts now moves its
// start to the day it was accepted, and fixes a duel's starts.
import { and, eq } from "drizzle-orm";
import type { ChallengeID } from "@topset/schema/ids.ts";
import { USUAL_WEEKS, usualWeek } from "@topset/training/milesScore.ts";
import { addDays, daysBetween } from "@topset/training/weeks.ts";
import { challengeMembers, challenges } from "../db/challenges.ts";
import type { Caller, Deps } from "./caller.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { firstDay, lastDay } from "./friendChallengeDates.ts";
import { LEAGUES_MAX, alreadyRunning, duelStarts, leaguesOf, todayOf } from "./friendChallengeStart.ts";
import { loadLifters } from "./friendLoad.ts";

const noChallenge = (): Failure =>
  failure("not_found", { message: "You're not in this challenge.", fix: "Pull to refresh your challenges." });
const refused = (message: string, fix: string): Failure => failure("not_allowed", { message, fix });

async function membership(deps: Deps, caller: Caller, id: ChallengeID) {
  const [row] = await deps.db
    .select()
    .from(challengeMembers)
    .innerJoin(challenges, eq(challenges.id, challengeMembers.challengeId))
    .where(and(eq(challengeMembers.athleteId, caller.athleteId), eq(challengeMembers.challengeId, id)));
  return row === undefined ? null : { member: row.challenge_members, challenge: row.challenges };
}

const mineOnly = (caller: Caller, id: ChallengeID) =>
  and(eq(challengeMembers.athleteId, caller.athleteId), eq(challengeMembers.challengeId, id));

type Found = NonNullable<Awaited<ReturnType<typeof membership>>>;

const isPair = (kind: Found["challenge"]["kind"]) =>
  kind === "week" || kind === "duel" || kind === "miles" || kind === "both";

/** Why the invite can't be accepted now, or null. */
async function acceptProblem(deps: Deps, caller: Caller, found: Found & { today: string }): Promise<Failure | null> {
  const { challenge, today } = found;
  if (challenge.invitedUntil <= deps.now() || challenge.pausedBy !== null || challenge.endsOn < today) {
    return refused("This invite ran out.", "Start a new challenge with them.");
  }
  const other = challenge.athleteId;
  const pair = { friend: other, kind: challenge.kind, except: challenge.id };
  if (isPair(challenge.kind) && (await alreadyRunning(deps, caller, pair))) {
    return refused("You already have one of these going.", "Finish it first.");
  }
  if (challenge.kind === "league" && (await leaguesOf(deps, caller)) >= LEAGUES_MAX) {
    return refused(`You're in ${LEAGUES_MAX} races already.`, "Leave one to join this one.");
  }
  return null;
}

/** Fixes both starts of a duel, or refuses when either side has no recent heavy set. */
async function fixDuelStarts(deps: Deps, caller: Caller, found: Found & { startsOn: string }): Promise<Failure | null> {
  const { challenge, startsOn } = found;
  const scope = { exerciseId: challenge.exerciseId ?? "", startsOn, other: challenge.athleteId };
  const starts = await duelStarts(deps, caller, scope);
  if (starts.some((start) => start.startLb === null)) {
    return refused(
      "A duel needs 3 workouts with this lift in the last 8 weeks, each of you, with a set at RPE 8 or harder.",
      "Pick a lift you both train often.",
    );
  }
  await Promise.all(
    starts.map((start) =>
      deps.db
        .update(challengeMembers)
        .set({ startLb: start.startLb, level: start.level, monthsLogged: start.monthsLogged })
        .where(and(eq(challengeMembers.athleteId, start.athleteId), eq(challengeMembers.challengeId, challenge.id))),
    ),
  );
  return null;
}

/** Fixes each side's usual week for an evened miles duel: the 4 weeks before it starts. */
async function fixUsualWeeks(deps: Deps, caller: Caller, found: { challenge: Found["challenge"]; startsOn: string }) {
  const { challenge, startsOn } = found;
  const lifters = await loadLifters(deps, caller, { friendIds: [challenge.athleteId], appOnly: true });
  const before = { from: addDays(startsOn, -USUAL_WEEKS * 7), to: addDays(startsOn, -1) };
  await Promise.all(
    lifters.map((lifter) =>
      deps.db
        .update(challengeMembers)
        .set({ usualM: usualWeek(lifter.moved, before) })
        .where(and(eq(challengeMembers.athleteId, lifter.id), eq(challengeMembers.challengeId, challenge.id))),
    ),
  );
}

/** Fixes what a duel or an evened miles duel is judged from, as it starts. */
async function fixStarts(deps: Deps, caller: Caller, found: Found & { startsOn: string }): Promise<Failure | null> {
  if (found.challenge.kind === "duel") {
    return fixDuelStarts(deps, caller, found);
  }
  if (found.challenge.kind === "miles" && found.challenge.even) {
    await fixUsualWeeks(deps, caller, found);
  }
  return null;
}

/** Joins. Accepting twice changes nothing. A pair's late start moves to today, or to the next Monday. */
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
  const late = isPair(challenge.kind) && challenge.startsOn < today;
  const startsOn = late ? firstDay(challenge.kind, challenge.starts, today) : challenge.startsOn;
  const notFixed = await fixStarts(deps, caller, { ...found, startsOn });
  if (notFixed !== null) {
    return notFixed;
  }
  if (late) {
    const weeks = Math.round((daysBetween(challenge.startsOn, challenge.endsOn) + 1) / 7);
    await deps.db
      .update(challenges)
      .set({ startsOn, endsOn: lastDay(challenge.kind, startsOn, weeks) })
      .where(eq(challenges.id, id));
  }
  await deps.db.update(challengeMembers).set({ state: "joined", updatedAt: deps.now() }).where(mineOnly(caller, id));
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

/** Ends the challenge for everyone with no result, once. */
export async function pauseChallenge(deps: Deps, caller: Caller, id: ChallengeID): Promise<Failure | null> {
  const found = await membership(deps, caller, id);
  if (found?.member.state !== "joined") {
    return noChallenge();
  }
  if (found.challenge.pausedBy !== null || found.challenge.endsOn < (await todayOf(deps, caller))) {
    return refused("This challenge has already ended.", "Start a rematch when you're ready.");
  }
  await deps.db
    .update(challenges)
    .set({ pausedBy: caller.athleteId, updatedAt: deps.now() })
    .where(eq(challenges.id, id));
  await deps.db.update(challengeMembers).set({ paused: true }).where(mineOnly(caller, id));
  return null;
}

/** Leaves a league or a goal; points so far count to Sunday. Leaving twice changes nothing. */
export async function leaveChallenge(deps: Deps, caller: Caller, id: ChallengeID): Promise<Failure | null> {
  const found = await membership(deps, caller, id);
  if (found === null || found.member.state === "declined") {
    return noChallenge();
  }
  if (isPair(found.challenge.kind)) {
    return refused("A week or a duel can be paused, not left.", "Pause it for illness or injury.");
  }
  if (found.member.state !== "left") {
    const leftOn = await todayOf(deps, caller);
    await deps.db
      .update(challengeMembers)
      .set({ state: "left", leftOn, updatedAt: deps.now() })
      .where(mineOnly(caller, id));
  }
  return null;
}
