// One member's score in one period of a challenge: sets done of sets planned for
// a week, plan points for a league week, pace for a duel, minutes for all
// cardio, and days trained against days planned for a goal.
import { duelScore, planPoints } from "@topset/training/challengeScore.ts";
import { metresIn, milesScore } from "@topset/training/milesScore.ts";
import { daysBetween } from "@topset/training/weeks.ts";
import type { Period } from "./friendChallengeDates.ts";
import type { ChallengeRow, ChallengeWorld, MemberRow } from "./friendChallengeLoad.ts";
import type { Lifter } from "./friendFigures.ts";
import { duelSide } from "./friendDuelStarts.ts";
import { headStartOf, sideOf } from "./friendSides.ts";
import { plannedOver, plannedSetsOver } from "./friendChallengePlans.ts";

/** Kinds scored by distance run, challenges and results alike. */
const RUN_KINDS: ReadonlySet<string> = new Set(["miles", "miles_goal", "miles_week", "miles_race"]);

export interface MemberScore {
  readonly score: number;
  readonly gainPct: number | null;
  readonly trained: number;
  readonly planned: number;
  /** Metres run in the span, for a miles duel or miles goal; null otherwise. */
  readonly metres: number | null;
  /** Working sets done and planned in the span, for a week between two. */
  readonly sets?: number;
  readonly plannedSets?: number;
  /** The days trained in the span, "2026-12-16", for a result's replay. */
  readonly days?: readonly string[];
  /** The side of the rope, in a week with several friends. */
  readonly side?: 0 | 1 | null;
  /** Metres a head start began them with. */
  readonly headStartM?: number | null;
}

interface Context {
  readonly world: Pick<ChallengeWorld, "plans" | "members">;
  readonly challenge: ChallengeRow;
  readonly period: Period;
}

/** Whether a member counts in a period: joined, or left on or after its first day. */
export const countsIn = (member: MemberRow, period: Period): boolean =>
  member.state === "joined" || (member.state === "left" && member.leftOn !== null && member.leftOn >= period.from);

const inSpan = (date: string, span: { from: string; to: string }) => date >= span.from && date <= span.to;

function duelOf(context: Context, member: MemberRow, scope: { lifter: Lifter; span: { from: string; to: string } }) {
  const { challenge, period } = context;
  const { lifter, span } = scope;
  const exposures = (lifter.history.get(challenge.exerciseId ?? "") ?? []).filter((e) => inSpan(e.local_date, span));
  const last = span.to < span.from ? period.from : span.to;
  const weeks = Math.max(1, Math.ceil((daysBetween(period.from, last) + 1) / 7));
  const side = duelSide(challenge, member, lifter);
  return duelScore(side, exposures, weeks);
}

/** A miles duel, miles goal or miles race: the distance, and an evened duel's percent of the runner's usual week. */
function milesOf(
  context: Context,
  member: MemberRow,
  ran: { lifter: Lifter; span: { from: string; to: string } },
): Omit<MemberScore, "trained"> {
  const { span } = ran;
  const { period } = context;
  const metres = span.to < span.from ? 0 : metresIn(period.kind === "miles" ? ran.lifter.moved : ran.lifter.runs, span);
  if (period.kind !== "miles") {
    return { score: metres, gainPct: null, planned: 0, metres };
  }
  const { even } = context.challenge;
  const headStartM = headStartOf(context.world, context.challenge, member);
  const score = milesScore(metres, member.usualM, even) + (headStartM ?? 0);
  // The phone shows an evened duel's percent beside the distance.
  return { score, gainPct: even ? score : null, planned: 0, metres, headStartM };
}

/** Whole minutes of every kind of cardio, rounded once over the span, so two who read the same tie. */
export function cardioMinutes(lifter: Lifter, span: { from: string; to: string }): number {
  const seconds = lifter.cardio
    .filter((day) => inSpan(day.local_date, span))
    .reduce((sum, day) => sum + day.seconds, 0);
  return Math.round(seconds / 60);
}

/** The member's score so far: up to today, or to the day they left. */
export function memberScore(context: Context, member: MemberRow, lifter: Lifter): MemberScore {
  const { period } = context;
  const span = {
    from: period.from,
    to: [period.to, lifter.today, member.leftOn ?? period.to].toSorted()[0] ?? period.to,
  };
  // A race on workouts counts lifting: a run or walk moves its own race.
  const days = (period.kind === "week" ? lifter.liftDays : lifter.days).filter((day) => inSpan(day, span));
  const trained = days.length;
  if (period.kind === "duel") {
    const duel = duelOf(context, member, { lifter, span });
    return { score: duel.pace, gainPct: duel.gainPct, trained, planned: 0, metres: null };
  }
  if (period.kind === "minutes") {
    return { score: cardioMinutes(lifter, span), gainPct: null, trained, planned: 0, metres: null };
  }
  if (RUN_KINDS.has(period.kind)) {
    return { ...milesOf(context, member, { lifter, span }), trained };
  }
  const planned = plannedOver(context, lifter);
  if (period.kind === "goal") {
    const counted = member.state === "left" ? Math.min(planned, trained) : planned;
    return { score: trained, gainPct: null, trained, planned: counted, metres: null, days };
  }
  if (period.kind === "week") {
    const done = days.reduce((sum, day) => sum + (lifter.liftSets.get(day) ?? 0), 0);
    const plannedSets = plannedSetsOver(context, lifter);
    // Sets past the plan never count, so nobody wins a week by overdoing it.
    const sets = Math.min(Math.round(done), plannedSets);
    const score = planPoints(sets, plannedSets);
    return {
      score,
      gainPct: null,
      trained,
      planned,
      metres: null,
      days,
      sets,
      plannedSets,
      side: sideOf(context.world, context.challenge, member),
    };
  }
  return {
    score: planPoints(trained, planned),
    gainPct: null,
    trained,
    planned,
    metres: null,
    days,
  };
}
