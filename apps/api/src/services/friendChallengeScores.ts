// One member's score in one period of a challenge: sets done of sets planned for
// a week between two, plan points for a league week, pace for a duel, minutes
// for all cardio, and days trained against days planned for a goal. Planned days come from the
// week's frozen plan, or from the plan as it stands for a week not yet frozen
// or a program that has grown since.
import { duelScore, planPoints } from "@topset/training/challengeScore.ts";
import { metresIn, milesScore } from "@topset/training/milesScore.ts";
import { addDays, daysBetween } from "@topset/training/weeks.ts";
import type { Period } from "./friendChallengeDates.ts";
import { weeksIn } from "./friendChallengeDates.ts";
import { planKey } from "./friendChallengeLoad.ts";
import type { ChallengeRow, ChallengeWorld, MemberRow } from "./friendChallengeLoad.ts";
import type { Lifter } from "./friendFigures.ts";
import { plannedIn, programmedIn, programmedSetsIn } from "./friendPlan.ts";

/** Kinds scored by distance run, challenges and results alike. */
const RUN_KINDS: ReadonlySet<string> = new Set(["miles", "miles_goal", "miles_week", "miles_race"]);

/** Days a week assumed for a lifter with no program and no usual days set. */
const DEFAULT_DAYS = 3;
/** Sets a workout assumed for a lifter with no program and no recent workouts. */
const DEFAULT_SETS = 15;
/** How far back a lifter with no program shows how many sets they usually do. */
const USUAL_SETS_DAYS = 56;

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
}

type Week = ReturnType<typeof weeksIn>[number];

/** The plan for one week of a challenge, cut to the days it covers. */
export function planFor(lifter: Lifter, week: Pick<Week, "from" | "to">): number {
  const days = daysBetween(week.from, week.to) + 1;
  return plannedIn(lifter.plan, week) ?? Math.max(1, Math.round((DEFAULT_DAYS * days) / 7));
}

/**
 * The week's plan as it was frozen, or the running program's when that asks
 * for more: a plan can't shrink to win a race, but one that grew is what the
 * lifter now trains, and their phone counts against it.
 */
function plannedFor(context: Pick<Context, "world" | "challenge">, lifter: Lifter, week: Week): number {
  const frozen = context.world.plans.get(planKey(lifter.id, context.challenge.id, week.weekOf));
  return frozen === undefined ? planFor(lifter, week) : Math.max(frozen.days, programmedIn(lifter.plan, week) ?? 0);
}

/** The middle day's sets over the 8 weeks before a week: what a workout is for a lifter with no program. */
function usualSets(lifter: Lifter, before: string): number {
  const since = addDays(before, -USUAL_SETS_DAYS);
  const days = [...lifter.liftSets].filter(([day, sets]) => day >= since && day < before && sets > 0);
  const sorted = days.map(([, sets]) => sets).toSorted((a, b) => a - b);
  return sorted[Math.floor(sorted.length / 2)] ?? DEFAULT_SETS;
}

/** Working sets for one week: the program's, or the days planned at the lifter's usual sets a workout. */
function setsPlanFor(lifter: Lifter, week: Week): number {
  return programmedSetsIn(lifter.plan, week) ?? Math.round(planFor(lifter, week) * usualSets(lifter, week.from));
}

/** The week's planned sets, under the same rule as its days: they never shrink, and grow with the program. */
function plannedSetsFor(context: Pick<Context, "world" | "challenge">, lifter: Lifter, week: Week): number {
  const frozen = context.world.plans.get(planKey(lifter.id, context.challenge.id, week.weekOf))?.sets ?? null;
  return frozen === null ? setsPlanFor(lifter, week) : Math.max(frozen, programmedSetsIn(lifter.plan, week) ?? 0);
}

interface Context {
  readonly world: Pick<ChallengeWorld, "plans">;
  readonly challenge: ChallengeRow;
  readonly period: Period;
}

function plannedOver(context: Context, lifter: Lifter, plan: typeof plannedFor = plannedFor): number {
  const { challenge, period } = context;
  return weeksIn({ from: challenge.startsOn, to: challenge.endsOn })
    .filter((week) => week.to >= period.from && week.from <= period.to)
    .reduce((sum, week) => sum + plan(context, lifter, week), 0);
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

/** Whole minutes of every kind of cardio, rounded once over the span, so two who read the same tie. */
function cardioMinutes(lifter: Lifter, span: { from: string; to: string }): number {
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
    const plannedSets = plannedOver(context, lifter, plannedSetsFor);
    // Sets past the plan never count, so nobody wins a week by overdoing it.
    const sets = Math.min(Math.round(done), plannedSets);
    const score = planPoints(sets, plannedSets);
    return { score, gainPct: null, trained, planned, metres: null, days, sets, plannedSets };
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
): { athleteId: Lifter["id"]; weekOf: string; planned: number; plannedSets: number }[] {
  // Only plan points freeze a plan; distance, minutes and a duel's gain need none.
  if (challenge.kind === "duel" || challenge.kind === "minutes" || RUN_KINDS.has(challenge.kind)) {
    return [];
  }
  return lifters.flatMap(({ member, lifter }) =>
    weeksIn({ from: challenge.startsOn, to: challenge.endsOn })
      .filter((week) => week.from <= lifter.today && member.state === "joined")
      .filter((week) => !world.plans.has(planKey(lifter.id, challenge.id, week.weekOf)))
      .map((week) => ({
        athleteId: lifter.id,
        weekOf: week.weekOf,
        planned: planFor(lifter, week),
        plannedSets: setsPlanFor(lifter, week),
      })),
  );
}
