// What a running challenge's board draws beyond the score (RFC 0030, part 6):
// the days each member trained in the running week or month, a lift duel's
// gain week by week against the usual gain for each level, a league's weeks
// won, season points and last week's top three, and a miles race's weeks won,
// distance so far and last week's top three. Read from the same
// loaded world as the scores, so a board costs no extra queries.
import type { LastWeek } from "@topset/schema/challenges.ts";
import { duelScore, seasonPoints, usualGainPct } from "@topset/training/challengeScore.ts";
import { metresIn } from "@topset/training/milesScore.ts";
import { addDays, daysBetween } from "@topset/training/weeks.ts";
import { isWholeSpan, periodsOf } from "./friendChallengeDates.ts";
import type { ChallengeRow, MemberRow, ResultRow } from "./friendChallengeLoad.ts";
import { nameOf } from "./friendChallengePast.ts";
import type { View } from "./friendChallengePast.ts";
import type { Lifter } from "./friendFigures.ts";

const PODIUM = 3;

/** The last day that counts for a member: today, their leaving day, or the span's end, whichever is first. */
const lastCounted = (to: string, lifter: Lifter, member: MemberRow) =>
  [to, lifter.today, member.leftOn ?? to].toSorted()[0] ?? to;

/** Days trained in the period running today, for a week, a league or a goal. */
export function daysOf(view: View, challenge: ChallengeRow, member: MemberRow): string[] | null {
  if (challenge.kind !== "week" && challenge.kind !== "league" && challenge.kind !== "goal") {
    return null;
  }
  const lifter = view.lifters.get(member.athleteId);
  const period = periodsOf(challenge).find((p) => !isWholeSpan(p) && p.from <= view.today && p.to >= view.today);
  if (lifter === undefined || period === undefined || member.state === "invited") {
    return null;
  }
  const to = lastCounted(period.to, lifter, member);
  return lifter.days.filter((day) => day >= period.from && day <= to);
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
  const side = { startLb: member.startLb ?? 0, level: member.level, monthsLogged: member.monthsLogged ?? 0 };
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

const weeksOf = (results: readonly ResultRow[], challenge: ChallengeRow) =>
  results.filter(
    (r) => r.challengeId === challenge.id && r.kind === (challenge.kind === "league" ? "league_week" : "miles_week"),
  );

/** A miles race member's distance over the race so far; null for other kinds and before they join. */
export function raceTotal(view: View, challenge: ChallengeRow, member: MemberRow): number | null {
  const lifter = view.lifters.get(member.athleteId);
  if (challenge.kind !== "miles_race" || lifter === undefined || member.state === "invited") {
    return null;
  }
  const to = lastCounted(challenge.endsOn, lifter, member);
  return to < challenge.startsOn ? 0 : metresIn(lifter.runs, { from: challenge.startsOn, to });
}

/** A league or miles race member's weeks won, and a league's season points, so far. */
export function seasonOf(
  results: readonly ResultRow[],
  challenge: ChallengeRow,
  member: MemberRow,
): { weeksWon: number | null; seasonPoints: number | null } {
  if (challenge.kind !== "league" && challenge.kind !== "miles_race") {
    return { weeksWon: null, seasonPoints: null };
  }
  const mine = weeksOf(results, challenge).filter((r) => r.athleteId === member.athleteId);
  return {
    weeksWon: mine.filter((r) => r.outcome === "won" || r.outcome === "tied").length,
    seasonPoints: challenge.kind === "league" ? seasonPoints(mine.map((r) => r.score)) : null,
  };
}

/** A league's or miles race's last finished week and its top three, people who tie sharing a place; null before one finishes. */
export function lastWeekOf(view: View, challenge: ChallengeRow, results: readonly ResultRow[]): LastWeek | null {
  if (challenge.kind !== "league" && challenge.kind !== "miles_race") {
    return null;
  }
  const weeks = weeksOf(results, challenge);
  const from = weeks
    .map((r) => r.fromDate)
    .toSorted()
    .at(-1);
  if (from === undefined) {
    return null;
  }
  const rows = weeks.filter((r) => r.fromDate === from).toSorted((a, b) => b.score - a.score);
  const places = rows.map((row) => ({
    athlete_id: row.athleteId,
    display_name: nameOf(view, { pair: false }, row.athleteId),
    me: row.athleteId === view.caller.athleteId,
    score: row.score,
    place: rows.findIndex((other) => other.score === row.score) + 1,
  }));
  return { from, to: rows[0]?.toDate ?? from, places: places.filter((p) => p.place <= PODIUM) };
}
