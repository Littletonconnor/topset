// The lifter's challenges: invites, running challenges
// with scores so far, past results for a year and the trophy case. Reading
// also freezes each week's plan once the week starts and stores any result
// now due, so scores never wait on a scheduled job.
import type { Challenge, ChallengeMember, Challenges } from "@topset/schema/challenges.ts";
import { addDays } from "@topset/training/weeks.ts";
import { challengePlans } from "../db/challenges.ts";
import type { Caller, Deps } from "./caller.ts";
import { isWholeSpan, periodsOf } from "./friendChallengeDates.ts";
import { loadChallengeWorld, planKey } from "./friendChallengeLoad.ts";
import type { ChallengeRow, ChallengeWorld, MemberRow, ResultRow } from "./friendChallengeLoad.ts";
import { nameOf, pairKind, pastOf } from "./friendChallengePast.ts";
import type { View } from "./friendChallengePast.ts";
import { finishDue, trophyCase } from "./friendChallengeResults.ts";
import { countsIn, memberScore, plansToFreeze } from "./friendChallengeScores.ts";
import { daysOf, duelTrail, lastWeekOf, raceTotal, seasonOf } from "./friendChallengeTrail.ts";
import type { MemberScore } from "./friendChallengeScores.ts";
import { loadLifters } from "./friendLoad.ts";
import { localDate } from "./periods.ts";
import { friendIdsOf } from "./friendships.ts";
import { writeMeta } from "./rows.ts";

const byStart = (a: Challenge, b: Challenge) => a.starts_on.localeCompare(b.starts_on);

const membersOf = (world: ChallengeWorld, challenge: ChallengeRow) =>
  world.members.filter((m) => m.challengeId === challenge.id);

/** The member's score in the period running today; null before they start or before it does. */
function scoreToday(view: View, challenge: ChallengeRow, member: MemberRow): MemberScore | null {
  const lifter = view.lifters.get(member.athleteId);
  const period = periodsOf(challenge).find((p) => !isWholeSpan(p) && p.from <= view.today && p.to >= view.today);
  if (member.state === "invited" || lifter === undefined || period === undefined || !countsIn(member, period)) {
    return null;
  }
  return memberScore({ world: view.world, challenge, period }, member, lifter);
}

/**
 * A goal reads in days trained of planned; a week or a league in its points
 * and its days of plan, a week in its sets too; a duel in its pace; runs in metres.
 */
function figuresOf(kind: ChallengeRow["kind"], score: MemberScore | null) {
  if (score === null) {
    return { score: null, metres: null, gain_pct: null, trained: null, planned: null, sets: null, planned_sets: null };
  }
  const goal = kind === "goal";
  const days = goal || kind === "week" || kind === "league" || kind === "both";
  return {
    score: goal ? null : score.score,
    metres: score.metres,
    gain_pct: score.gainPct,
    trained: days ? score.trained : null,
    planned: days ? score.planned : null,
    sets: score.sets ?? null,
    planned_sets: score.plannedSets ?? null,
  };
}

function liveMember(
  view: View,
  challenge: ChallengeRow,
  scope: { member: MemberRow; results: readonly ResultRow[] },
): ChallengeMember {
  const { member, results } = scope;
  const trail = duelTrail(view, challenge, member);
  const season = seasonOf(results, challenge, member);
  return {
    athlete_id: member.athleteId,
    display_name: nameOf(view, { pair: pairKind(challenge) }, member.athleteId),
    me: member.athleteId === view.caller.athleteId,
    state: member.state === "declined" ? "invited" : member.state,
    level: member.level,
    ...figuresOf(challenge.kind, scoreToday(view, challenge, member)),
    days: daysOf(view, challenge, member),
    gain_weeks: trail.gainWeeks,
    usual_pct: trail.usualPct,
    weeks_won: season.weeksWon,
    season_points: season.seasonPoints,
    total_m: raceTotal(view, challenge, member),
  };
}

function challengeOf(
  view: View,
  challenge: ChallengeRow,
  placed: { state: Challenge["state"]; results: readonly ResultRow[] },
): Challenge {
  const { state, results } = placed;
  const members = membersOf(view.world, challenge).filter((m) => m.state !== "declined");
  const mine = members.find((m) => m.athleteId === view.caller.athleteId);
  return {
    id: challenge.id,
    kind: challenge.kind,
    exercise_id: challenge.exerciseId,
    starts_on: challenge.startsOn,
    ends_on: challenge.endsOn,
    state,
    invited_by: challenge.athleteId,
    can_pause: state === "running" && mine?.state === "joined",
    goal_m: challenge.goalM,
    even: challenge.even,
    members: members.map((member) => liveMember(view, challenge, { member, results })),
    last_week: lastWeekOf(view, challenge, results),
  };
}

/** Whether nothing more is to come: every result stored, the pair broken up, or long past its end. */
function isOver(view: View, challenge: ChallengeRow, results: readonly ResultRow[]): boolean {
  const others = membersOf(view.world, challenge).filter((m) => m.athleteId !== view.caller.athleteId);
  const brokenPair = pairKind(challenge) && others.some((m) => !view.friends.has(m.athleteId));
  const finished = periodsOf(challenge).every((p) =>
    results.some((r) => r.challengeId === challenge.id && r.kind === p.kind && r.fromDate === p.from),
  );
  // Results are due within a day of the end; anything still open 3 days on never had two people counting.
  return brokenPair || finished || challenge.endsOn < addDays(view.today, -3);
}

/** Where a challenge stands for the reader: an invite, running, or nothing to show. */
function standing(view: View, challenge: ChallengeRow, results: readonly ResultRow[]): Challenge["state"] | null {
  const members = membersOf(view.world, challenge);
  const mine = members.find((m) => m.athleteId === view.caller.athleteId);
  if (challenge.pausedBy !== null || mine === undefined || mine.state === "declined") {
    return null;
  }
  if (isOver(view, challenge, results)) {
    return null;
  }
  const joined = members.filter((m) => m.state === "joined" || m.state === "left").length;
  if (joined >= 2 && mine.state !== "invited") {
    return "running";
  }
  return challenge.invitedUntil > view.now && challenge.endsOn >= view.today ? "invited" : null;
}

/** Freezes this week's plans where a week has started, and returns the plans with them. */
async function freezePlans(deps: Deps, caller: Caller, view: Omit<View, "today" | "now">): Promise<ChallengeWorld> {
  const fresh = view.world.challenges
    .filter((c) => c.pausedBy === null)
    .flatMap((challenge) => {
      const pairs = membersOf(view.world, challenge).flatMap((member) => {
        const lifter = view.lifters.get(member.athleteId);
        return lifter === undefined ? [] : [{ member, lifter }];
      });
      return plansToFreeze(view.world, challenge, pairs).map((plan) =>
        Object.assign(plan, { challengeId: challenge.id }),
      );
    });
  if (fresh.length === 0) {
    return view.world;
  }
  const meta = writeMeta(caller, deps.now());
  await deps.db
    .insert(challengePlans)
    .values(fresh.map((plan) => ({ ...meta, ...plan })))
    .onConflictDoNothing();
  const plans = new Map(view.world.plans);
  for (const plan of fresh) {
    plans.set(planKey(plan.athleteId, plan.challengeId, plan.weekOf), { days: plan.planned, sets: plan.plannedSets });
  }
  return { ...view.world, plans };
}

/** Invites, running challenges, past results and the reader's trophies. */
export async function getChallenges(deps: Deps, caller: Caller): Promise<Challenges> {
  const [loaded, friendIds] = await Promise.all([loadChallengeWorld(deps, caller), friendIdsOf(deps, caller)]);
  const others = [...new Set(loaded.members.map((m) => m.athleteId))].filter((id) => id !== caller.athleteId);
  const lifters = new Map(
    (await loadLifters(deps, caller, { friendIds: others, appOnly: true })).map((lifter) => [lifter.id, lifter]),
  );
  const friends = new Set(friendIds);
  const world = await freezePlans(deps, caller, { caller, world: loaded, friends, lifters });
  const results = await finishDue(deps, caller, { world, lifters });
  const today = lifters.get(caller.athleteId)?.today ?? localDate(deps.now(), "UTC");
  const view: View = { caller, world, friends, lifters, today, now: deps.now() };
  const placed = world.challenges.flatMap((challenge) => {
    const state = standing(view, challenge, results);
    return state === null ? [] : [challengeOf(view, challenge, { state, results })];
  });
  return {
    invites: placed.filter((c) => c.state === "invited").toSorted(byStart),
    running: placed.filter((c) => c.state === "running").toSorted(byStart),
    past: pastOf(view, results),
    trophies: trophyCase(results.filter((r) => r.athleteId === caller.athleteId)),
  };
}
