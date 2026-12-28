// The lifter's challenges: invites, running challenges
// with scores so far, past results for a year and the trophy case.
import type { Challenge, ChallengeMember, Challenges } from "@topset/schema/challenges.ts";
import type { ChallengeID } from "@topset/schema/ids.ts";
import { monthsWon, withMonths } from "./automaticTrophies.ts";
import type { Caller, Deps } from "./caller.ts";
import { daysOn, isWaiting } from "./friendChallengeBegin.ts";
import { periodOf } from "./friendChallengeDates.ts";
import type { ChallengeRow, MemberRow } from "./friendChallengeLoad.ts";
import { betweenTwo, nameOf, pastOf } from "./friendChallengePast.ts";
import { shownIn, standing } from "./friendChallengeStanding.ts";
import type { View } from "./friendChallengePast.ts";
import { gameOf } from "./friendGames.ts";
import type { Game } from "./friendGameTable.ts";
import { challengeView } from "./friendChallengeView.ts";
import { sideOf } from "./friendSides.ts";
import { localDate } from "./periods.ts";
import { trophyCase } from "./friendChallengeResults.ts";
import { isFinal } from "./friendResultRows.ts";
import { countsIn, memberScore } from "./friendChallengeScores.ts";
import { daysOf, duelTrail } from "./friendChallengeTrail.ts";
import type { MemberScore } from "./friendChallengeScores.ts";

const byStart = (a: Challenge, b: Challenge) => a.starts_on.localeCompare(b.starts_on);

/** The member's score so far, or the last one until its result is in; null before they start or before it does. */
function scoreToday(view: View, challenge: ChallengeRow, member: MemberRow): MemberScore | null {
  const lifter = view.lifters.get(member.athleteId);
  const period = periodOf(challenge);
  const isEarly = period.from > view.today;
  if (member.state === "invited" || lifter === undefined || isEarly || !countsIn(member, period)) {
    return null;
  }
  return memberScore({ world: view.world, challenge, period }, member, lifter);
}

/**
 * A week reads in its points, days of plan and sets; a duel in its pace; runs in metres.
 */
function figuresOf(kind: ChallengeRow["kind"], score: MemberScore | null) {
  if (score === null) {
    return { score: null, metres: null, gain_pct: null, trained: null, planned: null, sets: null, planned_sets: null };
  }
  const days = kind === "week";
  return {
    score: score.score,
    metres: score.metres,
    gain_pct: score.gainPct,
    trained: days ? score.trained : null,
    planned: days ? score.planned : null,
    sets: score.sets ?? null,
    planned_sets: score.plannedSets ?? null,
  };
}

/** What only games fill in. */
const NO_GAME = {
  squares: null,
  line: null,
  leg_m: null,
  baton: false,
  letters: null,
  target: null,
  answer: null,
  bests: null,
} satisfies Partial<ChallengeMember>;

function liveMember(
  view: View,
  challenge: ChallengeRow,
  scope: { member: MemberRow; game: Game | null },
): ChallengeMember {
  const { member, game } = scope;
  // Nothing counts until everyone has answered, whoever is in already.
  const counted = isWaiting(challenge) ? { ...member, state: "invited" as const } : member;
  const side = game?.sides.get(member.athleteId) ?? null;
  const score = side === null ? scoreToday(view, challenge, counted) : null;
  const trail = duelTrail(view, challenge, counted);
  return {
    athlete_id: member.athleteId,
    display_name: nameOf(view, { pair: betweenTwo(challenge) }, member.athleteId),
    me: member.athleteId === view.caller.athleteId,
    state: member.state === "declined" ? "invited" : member.state,
    level: member.level,
    ...figuresOf(challenge.kind, score),
    days: daysOf(view, challenge, counted),
    gain_weeks: trail.gainWeeks,
    usual_pct: trail.usualPct,
    side: sideOf(view.world, challenge, counted),
    head_start_m: score?.headStartM ?? null,
    ...NO_GAME,
    ...side,
  };
}

/** The reader's day an invite still waiting runs out; null for one that has begun. */
function answerBy(view: View, challenge: ChallengeRow): string | null {
  const zone = view.world.people.get(view.caller.athleteId)?.tz ?? "UTC";
  return isWaiting(challenge) ? localDate(challenge.invitedUntil, zone) : null;
}

function challengeOf(view: View, challenge: ChallengeRow, state: Challenge["state"]): Challenge {
  const members = shownIn(view, challenge);
  const mine = members.find((m) => m.athleteId === view.caller.athleteId);
  // A game has a picture from its first day; its card can be read before.
  const isOn = state === "running" && challenge.startsOn <= view.today;
  const game = isOn ? gameOf(view, challenge) : null;
  const { startsOn, endsOn } = daysOn(challenge, view.today);
  return {
    id: challenge.id,
    kind: challenge.kind,
    exercise_id: challenge.exerciseId,
    starts_on: startsOn,
    ends_on: endsOn,
    answer_by: answerBy(view, challenge),
    state,
    invited_by: challenge.athleteId,
    can_pause: state === "running" && mine?.state === "joined" && !challenge.several,
    goal_m: challenge.goalM,
    target: challenge.target,
    load_lb: challenge.loadLb,
    even: challenge.even,
    head_start: challenge.headStart,
    playing_for: challenge.playingFor,
    several: challenge.several,
    members: members.map((member) => liveMember(view, challenge, { member, game })),
    ball: null,
    card: challenge.card,
    sun: null,
    match: null,
    first: null,
    deck: null,
    ...game?.now,
  };
}

/** Invites, running challenges, past results and the reader's trophies. */
export async function getChallenges(deps: Deps, caller: Caller): Promise<Challenges> {
  const [{ view, results }, months] = await Promise.all([challengeView(deps, caller), monthsWon(deps, caller, [])]);
  const placed = view.world.challenges.flatMap((challenge) => {
    const state = standing(view, challenge, results);
    return state === null ? [] : [challengeOf(view, challenge, state)];
  });
  return {
    invites: placed.filter((c) => c.state === "invited").toSorted(byStart),
    running: placed.filter((c) => c.state === "running").toSorted(byStart),
    past: pastOf(view, results),
    trophies: withMonths(trophyCase(results.filter((r) => r.athleteId === caller.athleteId)), months, caller.athleteId),
  };
}

/**
 * One invite or running challenge, or null. One whose result can still change is running here, so a go done in
 * time and sent late still counts.
 */
export async function openChallenge(deps: Deps, caller: Caller, id: ChallengeID): Promise<Challenge | null> {
  const { view, results } = await challengeView(deps, caller);
  const challenge = view.world.challenges.find((each) => each.id === id);
  if (challenge === undefined) {
    return null;
  }
  const state = standing(
    view,
    challenge,
    results.filter((row) => isFinal(view.world, row)),
  );
  return state === null ? null : challengeOf(view, challenge, state);
}
