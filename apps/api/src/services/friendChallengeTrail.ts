// What a running challenge's board draws beyond the score:
// the days each member trained in a week, and a lift duel's
// gain week by week against the usual gain for each level. Read from the same
// loaded world as the scores, so a board costs no extra queries.
import { duelScore, usualGainPct } from "@topset/training/challengeScore.ts";
import { addDays, daysBetween } from "@topset/training/weeks.ts";
import type { ChallengeRow, MemberRow } from "./friendChallengeLoad.ts";
import type { View } from "./friendChallengePast.ts";
import { duelSide } from "./friendDuelStarts.ts";
import type { Lifter } from "./friendFigures.ts";

/** The last day that counts for a member: today, their leaving day, or the span's end, whichever is first. */
const lastCounted = (to: string, lifter: Lifter, member: MemberRow) =>
  [to, lifter.today, member.leftOn ?? to].toSorted()[0] ?? to;

/** Days trained so far in a week that is running today. */
export function daysOf(view: View, challenge: ChallengeRow, member: MemberRow): string[] | null {
  const { startsOn: from, endsOn } = challenge;
  if (challenge.kind !== "week" || from > view.today || endsOn < view.today) {
    return null;
  }
  const lifter = view.lifters.get(member.athleteId);
  if (lifter === undefined || member.state === "invited") {
    return null;
  }
  const to = lastCounted(endsOn, lifter, member);
  return lifter.days.filter((day) => day >= from && day <= to);
}

/** A duel's gain at the end of each week so far, and its usual gain over the whole duel. */
export function duelTrail(
  view: View,
  challenge: ChallengeRow,
  member: MemberRow,
): { gainWeeks: number[] | null; usualPct: number | null } {
  const lifter = view.lifters.get(member.athleteId);
  if (challenge.kind !== "duel" || lifter === undefined || member.state === "invited") {
    return { gainWeeks: null, usualPct: null };
  }
  const side = duelSide(challenge, member, lifter);
  const totalWeeks = Math.round((daysBetween(challenge.startsOn, challenge.endsOn) + 1) / 7);
  const usualPct = usualGainPct(side.level, side.monthsLogged, totalWeeks);
  const last = lastCounted(challenge.endsOn, lifter, member);
  if (last < challenge.startsOn) {
    return { gainWeeks: [], usualPct };
  }
  const exposures = lifter.history.get(challenge.exerciseId ?? "") ?? [];
  const weeks = Math.ceil((daysBetween(challenge.startsOn, last) + 1) / 7);
  const gainWeeks = Array.from({ length: weeks }, (_, i) => {
    const end = [addDays(challenge.startsOn, (i + 1) * 7 - 1), last].toSorted()[0] ?? last;
    const during = exposures.filter((e) => e.local_date >= challenge.startsOn && e.local_date <= end);
    return duelScore(side, during, i + 1).gainPct;
  });
  return { gainWeeks, usualPct };
}
