// Where a challenge stands for the one reading it, an invite, running or
// nothing to show, and who it shows.
import type { Challenge } from "@topset/schema/challenges.ts";
import { addDays } from "@topset/training/weeks.ts";
import { daysOn, isWaiting } from "./friendChallengeBegin.ts";
import { periodsOf } from "./friendChallengeDates.ts";
import type { ChallengeRow, ChallengeWorld, MemberRow, ResultRow } from "./friendChallengeLoad.ts";
import { betweenTwo } from "./friendChallengePast.ts";
import type { View } from "./friendChallengePast.ts";

export const membersOf = (world: ChallengeWorld, challenge: ChallengeRow) =>
  world.members.filter((m) => m.challengeId === challenge.id);

/**
 * Everyone a challenge shows. With several friends, someone who said no reads
 * as not having answered while it waits, and once it begins only those in it are left.
 */
export function shownIn(view: View, challenge: ChallengeRow): MemberRow[] {
  const members = membersOf(view.world, challenge);
  if (!challenge.several) {
    return members.filter((m) => m.state !== "declined");
  }
  if (isWaiting(challenge)) {
    return members.filter((m) => m.state !== "left");
  }
  // One from before challenges waited can be on with an invite still open.
  const open = challenge.invitedUntil > view.now;
  return members.filter((m) => m.state === "joined" || (open && m.state === "invited"));
}

/** Whether nothing more is to come: ended early, every result stored, the pair broken up, or long past its end. */
function isOver(view: View, challenge: ChallengeRow, results: readonly ResultRow[]): boolean {
  const others = membersOf(view.world, challenge).filter((m) => m.athleteId !== view.caller.athleteId);
  const brokenPair = betweenTwo(challenge) && others.some((m) => !view.friends.has(m.athleteId));
  const finished = periodsOf(challenge).every((p) =>
    results.some((r) => r.challengeId === challenge.id && r.kind === p.kind && r.fromDate === p.from),
  );
  // Results are due within a day of the end; anything still open 3 days on never had two people counting.
  return challenge.pausedBy !== null || brokenPair || finished || challenge.endsOn < addDays(view.today, -3);
}

/** Who is in it: someone who left a league counts to Sunday, but leaving several friends is the end of it. */
const isIn = (challenge: ChallengeRow, member: MemberRow) =>
  member.state === "joined" || (member.state === "left" && !challenge.several);

const isOn = (challenge: ChallengeRow, members: readonly MemberRow[]) =>
  !isWaiting(challenge) && members.filter((m) => isIn(challenge, m)).length >= 2;

/** Where a challenge stands for the reader: an invite, running, or nothing to show. */
export function standing(
  view: View,
  challenge: ChallengeRow,
  results: readonly ResultRow[],
): Challenge["state"] | null {
  const members = membersOf(view.world, challenge);
  const mine = members.find((m) => m.athleteId === view.caller.athleteId);
  if (mine === undefined || isOver(view, challenge, results)) {
    return null;
  }
  const joined = isIn(challenge, mine);
  if (joined && isOn(challenge, members)) {
    return "running";
  }
  const open = challenge.invitedUntil > view.now && daysOn(challenge, view.today).endsOn >= view.today;
  return open && (joined || mine.state === "invited") ? "invited" : null;
}
