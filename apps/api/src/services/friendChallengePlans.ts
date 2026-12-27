// What each person in a challenge planned for its weeks, in days and in sets:
// from the week's frozen plan, or from the plan as it stands for a week not yet
// frozen or a program that has grown since.
import { addDays, daysBetween } from "@topset/training/weeks.ts";
import { planWeeks } from "./friendChallengeDates.ts";
import type { Period } from "./friendChallengeDates.ts";
import { planKey } from "./friendChallengeLoad.ts";
import type { ChallengeRow, ChallengeWorld, MemberRow } from "./friendChallengeLoad.ts";
import type { Lifter } from "./friendFigures.ts";
import { plannedIn, programmedIn, programmedSetsIn } from "./friendPlan.ts";

/** Kinds counted against a plan; distance, minutes, a duel's gain and the other games need none. */
const PLAN_KINDS: ReadonlySet<string> = new Set(["week", "league", "goal", "both", "sun"]);

/** Days a week assumed for a lifter with no program and no usual days set. */
const DEFAULT_DAYS = 3;
/** Sets a workout assumed for a lifter with no program and no recent workouts. */
const DEFAULT_SETS = 15;
/** How far back a lifter with no program shows how many sets they usually do. */
const USUAL_SETS_DAYS = 56;

type Week = ReturnType<typeof planWeeks>[number];

interface Planning {
  readonly world: Pick<ChallengeWorld, "plans">;
  readonly challenge: ChallengeRow;
}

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
function plannedFor(context: Planning, lifter: Lifter, week: Week): number {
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
export function setsPlanFor(lifter: Lifter, week: Pick<Week, "from" | "to">): number {
  return programmedSetsIn(lifter.plan, week) ?? Math.round(planFor(lifter, week) * usualSets(lifter, week.from));
}

/** The week's planned sets, under the same rule as its days: they never shrink, and grow with the program. */
function plannedSetsFor(context: Planning, lifter: Lifter, week: Week): number {
  const frozen = context.world.plans.get(planKey(lifter.id, context.challenge.id, week.weekOf))?.sets ?? null;
  return frozen === null ? setsPlanFor(lifter, week) : Math.max(frozen, programmedSetsIn(lifter.plan, week) ?? 0);
}

interface Over extends Planning {
  readonly period: Pick<Period, "from" | "to">;
}

function sumOver(context: Over, lifter: Lifter, plan: typeof plannedFor): number {
  const { challenge, period } = context;
  return planWeeks(challenge)
    .filter((week) => week.to >= period.from && week.from <= period.to)
    .reduce((sum, week) => sum + plan(context, lifter, week), 0);
}

/** Days planned over every week of a challenge in the period. */
export const plannedOver = (context: Over, lifter: Lifter): number => sumOver(context, lifter, plannedFor);

/** Sets planned over every week of a challenge in the period. */
export const plannedSetsOver = (context: Over, lifter: Lifter): number => sumOver(context, lifter, plannedSetsFor);

/** The weeks of a challenge each joined member has reached, by their own today, that have no frozen plan yet. */
export function plansToFreeze(
  world: Pick<ChallengeWorld, "plans">,
  challenge: ChallengeRow,
  lifters: readonly { member: MemberRow; lifter: Lifter }[],
): { athleteId: Lifter["id"]; weekOf: string; planned: number; plannedSets: number }[] {
  if (!PLAN_KINDS.has(challenge.kind)) {
    return [];
  }
  return lifters.flatMap(({ member, lifter }) =>
    planWeeks(challenge)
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
