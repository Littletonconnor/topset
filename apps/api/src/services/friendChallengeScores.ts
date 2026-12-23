// One member's score in one period of a challenge (RFC 0030, part 6): plan
// points for a week or a league week, pace for a duel, and
// days trained against days planned for a goal. Planned days come from the
// week's frozen plan, or from the plan as it stands for a week not yet frozen.
import { duelScore, planPoints } from "@topset/training/challengeScore.ts";
import { metresIn, milesScore } from "@topset/training/milesScore.ts";
import { daysBetween } from "@topset/training/weeks.ts";
import type { Period } from "./friendChallengeDates.ts";
import { weeksIn } from "./friendChallengeDates.ts";
import { planKey } from "./friendChallengeLoad.ts";
import type { ChallengeRow, ChallengeWorld, MemberRow } from "./friendChallengeLoad.ts";
import type { Lifter } from "./friendFigures.ts";
import { plannedIn } from "./friendLoad.ts";

/** Kinds scored by distance run, challenges and results alike. */
const RUN_KINDS: ReadonlySet<string> = new Set(["miles", "miles_goal", "miles_week", "miles_race"]);

/** Days a week assumed for a lifter with no program and no usual days set. */
const DEFAULT_DAYS = 3;

export interface MemberScore {
  readonly score: number;
  readonly gainPct: number | null;
  readonly trained: number;
  readonly planned: number;
  /** Metres run in the span, for a miles duel or miles goal; null otherwise. */
  readonly metres: number | null;
  /** The days trained in the span, "2026-12-16", for a result's replay. */
  readonly days?: readonly string[];
}

/** The plan for one week of a challenge, cut to the days it covers. */
export function planFor(lifter: Lifter, week: { from: string; to: string }): number {
  const days = daysBetween(week.from, week.to) + 1;
  return plannedIn(lifter.plan, week) ?? Math.max(1, Math.round((DEFAULT_DAYS * days) / 7));
}

interface Context {
  readonly world: Pick<ChallengeWorld, "plans">;
  readonly challenge: ChallengeRow;
  readonly period: Period;
}

function plannedOver(context: Context, lifter: Lifter): number {
  const { world, challenge, period } = context;
  return weeksIn({ from: challenge.startsOn, to: challenge.endsOn })
    .filter((week) => week.to >= period.from && week.from <= period.to)
    .reduce(
      (sum, week) => sum + (world.plans.get(planKey(lifter.id, challenge.id, week.weekOf)) ?? planFor(lifter, week)),
      0,
    );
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
  const side = { startLb: member.startLb ?? 0, level: member.level, monthsLogged: member.monthsLogged ?? 0 };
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
  const score = milesScore(metres, member.usualM, even);
  // The phone shows an evened duel's percent beside the distance.
  return { score, gainPct: even ? score : null, planned: 0, metres };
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
  if (RUN_KINDS.has(period.kind)) {
    return { ...milesOf(context, member, { lifter, span }), trained };
  }
  const planned = plannedOver(context, lifter);
  if (period.kind === "goal") {
    const counted = member.state === "left" ? Math.min(planned, trained) : planned;
    return { score: trained, gainPct: null, trained, planned: counted, metres: null, days };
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

/** The weeks of a challenge each joined member has reached, by their own today, that have no frozen plan yet. */
export function plansToFreeze(
  world: Pick<ChallengeWorld, "plans">,
  challenge: ChallengeRow,
  lifters: readonly { member: MemberRow; lifter: Lifter }[],
): { athleteId: Lifter["id"]; weekOf: string; planned: number }[] {
  // Only plan points freeze a plan; distance and a duel's gain need none.
  if (challenge.kind === "duel" || RUN_KINDS.has(challenge.kind)) {
    return [];
  }
  return lifters.flatMap(({ member, lifter }) =>
    weeksIn({ from: challenge.startsOn, to: challenge.endsOn })
      .filter((week) => week.from <= lifter.today && member.state === "joined")
      .filter((week) => !world.plans.has(planKey(lifter.id, challenge.id, week.weekOf)))
      .map((week) => ({ athleteId: lifter.id, weekOf: week.weekOf, planned: planFor(lifter, week) })),
  );
}
