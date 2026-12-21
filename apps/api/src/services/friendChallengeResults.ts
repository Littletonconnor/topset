// Results (RFC 0030, part 6): each period's scores, stored once when it is
// due and never changed, so a workout edited later changes History and not
// the result. Trophies and the record between two lifters read stored rows.
import { and, eq, inArray } from "drizzle-orm";
import type { HeadToHead, TrophyCount } from "@topset/schema/challengeParts.ts";
import type { AthleteID } from "@topset/schema/ids.ts";
import { goalReached, headToHead, outcomes, seasonPoints, trophiesOf } from "@topset/training/challengeScore.ts";
import { milesGoalReached } from "@topset/training/milesScore.ts";
import type { Outcome } from "@topset/training/challengeScore.ts";
import { challengeMembers, challengeResults } from "../db/challenges.ts";
import type { Caller, Deps } from "./caller.ts";
import { isDue, periodsOf } from "./friendChallengeDates.ts";
import type { Period } from "./friendChallengeDates.ts";
import type { ChallengeRow, ChallengeWorld, MemberRow, ResultRow } from "./friendChallengeLoad.ts";
import { countsIn, memberScore } from "./friendChallengeScores.ts";
import type { MemberScore } from "./friendChallengeScores.ts";
import type { Lifter } from "./friendFigures.ts";
import { writeMeta } from "./rows.ts";

type NewResult = typeof challengeResults.$inferInsert;

const resultKey = (row: { challengeId: string; kind: string; fromDate: string }) =>
  `${row.challengeId}:${row.kind}:${row.fromDate}`;

/** Whether the member lost the challenge this one is a rematch of. */
function lostTheFirst(world: ChallengeWorld, challenge: ChallengeRow, athleteId: AthleteID): boolean {
  return world.results.some(
    (r) => r.challengeId === challenge.rematchOf && r.athleteId === athleteId && r.outcome === "lost",
  );
}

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

function outcomesOf(challenge: ChallengeRow, period: Period, scores: readonly MemberScore[]): Outcome[] {
  if (period.kind === "miles_goal") {
    const reached = milesGoalReached(
      scores.reduce((total, s) => total + (s.metres ?? 0), 0),
      challenge.goalM ?? 0,
    );
    return scores.map(() => (reached ? "won" : "lost"));
  }
  if (period.kind === "both") {
    // No winner: both made their own plan, or neither gets the week.
    const both = scores.every((s) => goalReached(s.trained, s.planned));
    return scores.map(() => (both ? "won" : "lost"));
  }
  if (period.kind === "goal") {
    const sum = (pick: (s: MemberScore) => number) => scores.reduce((total, s) => total + pick(s), 0);
    const reached = goalReached(
      sum((s) => s.trained),
      sum((s) => s.planned),
    );
    return scores.map(() => (reached ? "won" : "lost"));
  }
  return outcomes(scores.map((s) => s.score));
}

/** The members who count in a period and still have an account. */
function countedIn(context: PeriodContext, lifters: ReadonlyMap<AthleteID, Lifter>) {
  return context.world.members
    .filter((m) => m.challengeId === context.challenge.id && countsIn(m, context.period))
    .flatMap((member) => {
      const lifter = lifters.get(member.athleteId);
      return lifter === undefined ? [] : [{ member, lifter }];
    });
}

/** A week's, league week's or goal's days trained and planned, kept for the result's replay. */
function dayCounts(score: MemberScore | undefined): Pick<NewResult, "trained" | "planned" | "days"> {
  if (score?.days === undefined) {
    return { trained: null, planned: null, days: null };
  }
  return { trained: score.trained, planned: score.planned, days: [...score.days] };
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
    const kept = dayCounts(scores[i]);
    return {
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
      score: scores[i]?.score ?? 0,
      gainPct: scores[i]?.gainPct ?? null,
      metres: scores[i]?.metres ?? null,
      outcome: results[i] ?? "lost",
      rematch: challenge.rematchOf !== null && lostTheFirst(world, challenge, member.athleteId),
      trained: kept.trained,
      planned: kept.planned,
      days: kept.days,
    };
  });
}

/**
 * Stores every result now due in the given challenges and returns all stored
 * results, old and new. A paused challenge, or one fewer than two people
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
  for (const challenge of world.challenges.filter((c) => c.pausedBy === null)) {
    const open = periodsOf(challenge).filter(
      (period) => !have.has(resultKey({ challengeId: challenge.id, kind: period.kind, fromDate: period.from })),
    );
    for (const period of open) {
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

/** A friend's trophy case and the caller's record against them in weeks, duels and miles duels. */
export async function rivalryWith(
  deps: Deps,
  caller: Caller,
  friendId: AthleteID,
): Promise<{ record: HeadToHead; trophies: TrophyCount[] }> {
  const [theirs, shared] = await Promise.all([
    deps.db.select().from(challengeResults).where(eq(challengeResults.athleteId, friendId)),
    deps.db
      .select({ id: challengeMembers.challengeId })
      .from(challengeMembers)
      .where(eq(challengeMembers.athleteId, friendId)),
  ]);
  const ids = shared.map((row) => row.id);
  const mine =
    ids.length === 0
      ? []
      : await deps.db
          .select()
          .from(challengeResults)
          .where(and(eq(challengeResults.athleteId, caller.athleteId), inArray(challengeResults.challengeId, ids)));
  return { record: headToHead(mine), trophies: trophyCase(theirs) };
}
