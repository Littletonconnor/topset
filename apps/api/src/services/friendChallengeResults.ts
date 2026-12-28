// Results: each period's scores, stored as soon as it is over. A workout that
// syncs in the next 12 hours still counts; after that they never change, so one
// edited later changes History and not the result. Trophies read stored rows.
import type { TrophyCount } from "@topset/schema/challengeParts.ts";
import type { AthleteID } from "@topset/schema/ids.ts";
import { groupOutcomes, outcomes } from "@topset/training/challengeScore.ts";
import { trophiesOf } from "@topset/training/challengeTrophies.ts";
import { tugPull } from "@topset/training/tugOfWar.ts";
import type { Outcome } from "@topset/training/challengeScore.ts";
import { challengeResults } from "../db/challengeResults.ts";
import type { Caller, Deps } from "./caller.ts";
import { isWaiting } from "./friendChallengeBegin.ts";
import { isDue, periodOf } from "./friendChallengeDates.ts";
import type { Period } from "./friendChallengeDates.ts";
import type { ChallengeRow, ChallengeWorld, ResultRow } from "./friendChallengeLoad.ts";
import { countsIn, memberScore } from "./friendChallengeScores.ts";
import type { MemberScore } from "./friendChallengeScores.ts";
import type { Lifter } from "./friendFigures.ts";
import { lostTheFirst } from "./friendRematches.ts";
import { gameResults } from "./friendGameResults.ts";
import { gameOf } from "./friendGames.ts";
import { LATEST_RESULT, changedResults, isFinal } from "./friendResultRows.ts";
import type { NewResult } from "./friendResultRows.ts";
import { writeMeta } from "./rows.ts";

const resultKey = (row: { challengeId: string; kind: string; fromDate: string }) =>
  `${row.challengeId}:${row.kind}:${row.fromDate}`;

const rowKey = (row: ResultRow) => `${resultKey(row)}:${row.athleteId}`;

interface PeriodContext {
  readonly world: ChallengeWorld;
  readonly challenge: ChallengeRow;
  readonly period: Period;
}

/** A week with several friends goes to the side that pulled harder. */
function tugOutcomes(scores: readonly MemberScore[]): Outcome[] {
  const sided = scores.map((s) => ({ side: s.side ?? null, score: s.score }));
  const [one, other] = outcomes([tugPull(sided, 0), tugPull(sided, 1)]);
  return scores.map((s) => (s.side === 0 ? one : other) ?? "tied");
}

/** Who won a period, in the order of the scores. */
export function outcomesOf(
  challenge: Pick<ChallengeRow, "several">,
  period: Period,
  scores: readonly MemberScore[],
): Outcome[] {
  if (period.kind === "week" && scores.every((s) => typeof s.side === "number")) {
    return tugOutcomes(scores);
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

/** A week's days and sets, trained and planned, kept for the result's replay. */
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
  const scored = counted.map(({ member, lifter }) => ({ member, score: memberScore(context, member, lifter) }));
  const scores = scored.map(({ score }) => score);
  const results = outcomesOf(challenge, period, scores);
  const { createdAt, createdBy, updatedAt, updatedBy } = context.meta;
  return scored.map(({ member, score }, i) =>
    Object.assign(planCounts(score), {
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
    }),
  );
}

/**
 * Stores every result now due in the given challenges, brings those not final yet up to date, and returns all
 * stored results. A paused challenge, one still waiting for answers, or one fewer than two people
 * joined, gets no more results.
 */
export async function finishDue(
  deps: Deps,
  caller: Caller,
  context: { world: ChallengeWorld; lifters: ReadonlyMap<AthleteID, Lifter> },
): Promise<ResultRow[]> {
  const { world, lifters } = context;
  const now = deps.now();
  const fresh: NewResult[] = [];
  const meta = writeMeta(caller, now);
  for (const challenge of world.challenges.filter((c) => c.pausedBy === null && !isWaiting(c))) {
    const period = periodOf(challenge);
    const key = resultKey({ challengeId: challenge.id, kind: period.kind, fromDate: period.from });
    const have = world.results.filter((row) => resultKey(row) === key);
    if (have.some((row) => isFinal(world, row))) {
      continue;
    }
    const game = gameOf({ world, lifters, now }, challenge);
    const rows =
      game === null
        ? periodResults(deps, { world, challenge, period, meta }, lifters)
        : gameResults({ world, challenge, period, now, meta }, game);
    fresh.push(...changedResults({ world, now }, have, rows));
  }
  if (fresh.length === 0) {
    return [...world.results];
  }
  const { athleteId, challengeId, kind, fromDate } = challengeResults;
  const saved = await deps.db
    .insert(challengeResults)
    .values(fresh)
    .onConflictDoUpdate({ target: [athleteId, challengeId, kind, fromDate], set: LATEST_RESULT })
    .returning();
  return [...new Map([...world.results, ...saved].map((row) => [rowKey(row), row])).values()];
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
