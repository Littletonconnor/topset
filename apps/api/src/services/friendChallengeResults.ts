// Results: each period's scores, stored once when it is
// due and never changed, so a workout edited later changes History and not
// the result. Trophies read stored rows.
import type { TrophyCount } from "@topset/schema/challengeParts.ts";
import type { AthleteID } from "@topset/schema/ids.ts";
import { goalReached, groupOutcomes, outcomes, seasonPoints } from "@topset/training/challengeScore.ts";
import { trophiesOf } from "@topset/training/challengeTrophies.ts";
import { milesGoalReached } from "@topset/training/milesScore.ts";
import { tugPull } from "@topset/training/tugOfWar.ts";
import type { Outcome } from "@topset/training/challengeScore.ts";
import { challengeResults } from "../db/challengeResults.ts";
import type { Caller, Deps } from "./caller.ts";
import { isWaiting } from "./friendChallengeBegin.ts";
import { isDue, periodsOf } from "./friendChallengeDates.ts";
import type { Period } from "./friendChallengeDates.ts";
import type { ChallengeRow, ChallengeWorld, MemberRow, ResultRow } from "./friendChallengeLoad.ts";
import { countsIn, memberScore } from "./friendChallengeScores.ts";
import type { MemberScore } from "./friendChallengeScores.ts";
import type { Lifter } from "./friendFigures.ts";
import { lostTheFirst } from "./friendRematches.ts";
import { gameResults } from "./friendGameResults.ts";
import { gameOf } from "./friendGames.ts";
import { writeMeta } from "./rows.ts";

type NewResult = typeof challengeResults.$inferInsert;

const resultKey = (row: { challengeId: string; kind: string; fromDate: string }) =>
  `${row.challengeId}:${row.kind}:${row.fromDate}`;

const NO_SCORE: MemberScore = { score: 0, gainPct: null, trained: 0, planned: 0, metres: null };

type Scored = Pick<ResultRow, "challengeId" | "kind" | "athleteId" | "score">;

interface PeriodContext {
  readonly world: ChallengeWorld;
  readonly challenge: ChallengeRow;
  readonly period: Period;
  /** Results stored so far, this read's included, for a season's sum. */
  readonly stored: readonly Scored[];
}

function scored(context: PeriodContext, counted: readonly { member: MemberRow; lifter: Lifter }[]): MemberScore[] {
  const { challenge, period, stored } = context;
  if (period.kind === "season") {
    return counted.map(({ member }) => {
      const weeks = stored.filter(
        (r) => r.challengeId === challenge.id && r.kind === "league_week" && r.athleteId === member.athleteId,
      );
      return { score: seasonPoints(weeks.map((r) => r.score)), gainPct: null, trained: 0, planned: 0, metres: null };
    });
  }
  return counted.map(({ member, lifter }) => memberScore(context, member, lifter));
}

/** A week with several friends goes to the side that pulled harder. */
function tugOutcomes(scores: readonly MemberScore[]): Outcome[] {
  const sided = scores.map((s) => ({ side: s.side ?? null, score: s.score }));
  const [one, other] = outcomes([tugPull(sided, 0), tugPull(sided, 1)]);
  return scores.map((s) => (s.side === 0 ? one : other) ?? "tied");
}

/** Who won a period, in the order of the scores. */
export function outcomesOf(
  challenge: Pick<ChallengeRow, "goalM" | "several">,
  period: Period,
  scores: readonly MemberScore[],
): Outcome[] {
  if (period.kind === "miles_goal") {
    const reached = milesGoalReached(
      scores.reduce((total, s) => total + (s.metres ?? 0), 0),
      challenge.goalM ?? 0,
    );
    return scores.map(() => (reached ? "won" : "lost"));
  }
  if (period.kind === "week" && scores.every((s) => typeof s.side === "number")) {
    return tugOutcomes(scores);
  }
  if (period.kind === "both") {
    // No winner: both made their own plan, or neither gets the week.
    const both = scores.every((s) => goalReached(s.trained, s.planned));
    return scores.map(() => (both ? "won" : "lost"));
  }
  if (period.kind === "goal") {
    const trained = scores.reduce((total, s) => total + s.trained, 0);
    const reached = goalReached(
      trained,
      scores.reduce((total, s) => total + s.planned, 0),
    );
    return scores.map(() => (reached ? "won" : "lost"));
  }
  // The biggest gain wins a duel; the pace beside it is for the app from before.
  const decided = scores.map((s) => (period.kind === "duel" ? (s.gainPct ?? 0) : s.score));
  return challenge.several ? groupOutcomes(decided) : outcomes(decided);
}

/** The members who count in a period and still have an account. Leaving several friends leaves the result too. */
function countedIn(context: PeriodContext, lifters: ReadonlyMap<AthleteID, Lifter>) {
  return context.world.members
    .filter((m) => m.challengeId === context.challenge.id && countsIn(m, context.period))
    .filter((m) => !context.challenge.several || m.state === "joined")
    .flatMap((member) => {
      const lifter = lifters.get(member.athleteId);
      return lifter === undefined ? [] : [{ member, lifter }];
    });
}

/** A week's, league week's or goal's days trained and planned, and a week's sets, kept for the result's replay. */
function planCounts(score: MemberScore): Pick<NewResult, "trained" | "planned" | "days" | "sets" | "plannedSets"> {
  const { trained, planned, days, sets = null, plannedSets = null } = score;
  return days === undefined ? { sets, plannedSets } : { trained, planned, days: [...days], sets, plannedSets };
}

/** One period's rows, or none while it is not due or fewer than two people count. */
function periodResults(
  deps: Deps,
  context: PeriodContext & { meta: ReturnType<typeof writeMeta> },
  lifters: ReadonlyMap<AthleteID, Lifter>,
): NewResult[] {
  const { world, challenge, period } = context;
  const counted = countedIn(context, lifters);
  const zones = counted.map(({ member }) => world.people.get(member.athleteId)?.tz ?? "UTC");
  if (counted.length < 2 || !isDue(period, zones, deps.now())) {
    return [];
  }
  const scores = scored(context, counted);
  const results = outcomesOf(challenge, period, scores);
  const { createdAt, createdBy, updatedAt, updatedBy } = context.meta;
  return counted.map(({ member }, i) => {
    const score = scores[i] ?? NO_SCORE;
    return Object.assign(planCounts(score), {
      createdAt,
      createdBy,
      updatedAt,
      updatedBy,
      challengeId: challenge.id,
      kind: period.kind,
      fromDate: period.from,
      athleteId: member.athleteId,
      exerciseId: challenge.exerciseId,
      toDate: period.to,
      score: score.score,
      gainPct: score.gainPct,
      metres: score.metres,
      side: score.side ?? null,
      headStartM: score.headStartM ?? null,
      outcome: results[i] ?? "lost",
      rematch: challenge.rematchOf !== null && lostTheFirst(world, challenge, member.athleteId),
    });
  });
}

/**
 * Stores every result now due in the given challenges and returns all stored
 * results, old and new. A paused challenge, one still waiting for answers, or one fewer than two people
 * joined, gets no more results.
 */
export async function finishDue(
  deps: Deps,
  caller: Caller,
  context: { world: ChallengeWorld; lifters: ReadonlyMap<AthleteID, Lifter> },
): Promise<ResultRow[]> {
  const { world, lifters } = context;
  const have = new Set(world.results.map(resultKey));
  const fresh: NewResult[] = [];
  const meta = writeMeta(caller, deps.now());
  for (const challenge of world.challenges.filter((c) => c.pausedBy === null && !isWaiting(c))) {
    const game = gameOf({ world, lifters, now: deps.now() }, challenge);
    const open = periodsOf(challenge).filter(
      (period) => !have.has(resultKey({ challengeId: challenge.id, kind: period.kind, fromDate: period.from })),
    );
    for (const period of open) {
      if (game !== null) {
        fresh.push(...gameResults({ world, challenge, period, now: deps.now(), meta }, game));
        continue;
      }
      const stored = [...world.results, ...fresh];
      fresh.push(...periodResults(deps, { world, challenge, period, stored, meta }, lifters));
    }
  }
  if (fresh.length === 0) {
    return [...world.results];
  }
  const inserted = await deps.db.insert(challengeResults).values(fresh).onConflictDoNothing().returning();
  return [...world.results, ...inserted];
}

/** Each trophy kind the rows earn, with how many times. */
export function trophyCase(rows: readonly ResultRow[]): TrophyCount[] {
  const counts = new Map<TrophyCount["kind"], number>();
  for (const row of rows) {
    for (const kind of trophiesOf(row)) {
      counts.set(kind, (counts.get(kind) ?? 0) + 1);
    }
  }
  return [...counts].map(([kind, count]) => ({ kind, count }));
}
