// What sets people in a challenge apart before anyone does anything: the order
// they joined in, the side of the rope that puts them on, and how far along the
// trail a head start lets them begin.
import { headStarts } from "@topset/training/milesScore.ts";
import { tugSide } from "@topset/training/tugOfWar.ts";
import { daysBetween } from "@topset/training/weeks.ts";
import type { ChallengeRow, ChallengeWorld, MemberRow } from "./friendChallengeLoad.ts";

/** Everyone who has been in it in the order they joined, whoever started it first. */
export function byJoining(world: Pick<ChallengeWorld, "members">, challenge: ChallengeRow): MemberRow[] {
  const order = (m: MemberRow) => (m.athleteId === challenge.athleteId ? 0 : (m.joinedAt?.getTime() ?? 1));
  return world.members
    .filter((m) => m.challengeId === challenge.id && (m.state === "joined" || m.state === "left"))
    .toSorted((a, b) => order(a) - order(b) || a.athleteId.localeCompare(b.athleteId));
}

const isIn = (member: MemberRow) => member.state === "joined";

/** Which side of the rope someone is on, in a week with several friends; null in any other. */
export function sideOf(
  world: Pick<ChallengeWorld, "members">,
  challenge: ChallengeRow,
  member: MemberRow,
): 0 | 1 | null {
  if (challenge.kind !== "week" || !challenge.several || !isIn(member)) {
    return null;
  }
  const everyone = byJoining(world, challenge);
  const placed = everyone.flatMap((each, place) => (isIn(each) ? [{ id: each.athleteId, side: tugSide(place) }] : []));
  const isSplit = new Set(placed.map((each) => each.side)).size === 2;
  // People keep their side when someone leaves, until that would leave nobody to pull against.
  const place = placed.findIndex((each) => each.id === member.athleteId);
  return isSplit ? (placed[place]?.side ?? null) : tugSide(Math.max(0, place));
}

/** Metres of a start someone gets in a miles duel with one; null without. */
export function headStartOf(
  world: Pick<ChallengeWorld, "members">,
  challenge: ChallengeRow,
  member: MemberRow,
): number | null {
  if (challenge.kind !== "miles" || !challenge.headStart) {
    return null;
  }
  const people = byJoining(world, challenge).filter(isIn);
  const days = daysBetween(challenge.startsOn, challenge.endsOn) + 1;
  const starts = headStarts(
    people.map((each) => each.usualM),
    days,
  );
  return starts[people.findIndex((each) => each.athleteId === member.athleteId)] ?? 0;
}
