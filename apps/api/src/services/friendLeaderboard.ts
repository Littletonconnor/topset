// The leaderboard across the reader and their friends: challenges won, who
// holds each record, weeks finished and new bests, each friend's figures
// through their own sharing switches. MCP never calls this file.
import { inArray } from "drizzle-orm";
import type { TrophyCount } from "@topset/schema/challengeParts.ts";
import { LEADER_WEEKS } from "@topset/schema/friendLeaderboard.ts";
import type { FriendLeaderboard, Leader } from "@topset/schema/friendLeaderboard.ts";
import type { AthleteID } from "@topset/schema/ids.ts";
import { challengeTrophy } from "@topset/training/challengeTrophies.ts";
import { addDays, weekStart } from "@topset/training/weeks.ts";
import { challengeResults } from "../db/challengeResults.ts";
import type { Caller, Deps } from "./caller.ts";
import type { ResultRow } from "./friendChallengeLoad.ts";
import { runsBetween } from "./friendMileRuns.ts";
import { newBestsIn } from "./friendMonth.ts";
import { peopleOf } from "./friendPeople.ts";
import { latestBests, recordsOf } from "./friendRecords.ts";
import type { Person } from "./friendStrength.ts";
import { programsSince, weeksFinished } from "./friendWeeks.ts";
import { friendIdsOf } from "./friendships.ts";
import { localDate } from "./periods.ts";
import type { ActiveProgram } from "./programs.ts";

const firstWeek = (today: string): string => addDays(weekStart(today), -7 * (LEADER_WEEKS - 1));

/** One trophy for each challenge the rows won, however many results it left; the kind won most first. */
export function challengesWon(rows: readonly ResultRow[]): TrophyCount[] {
  const won = new Map<string, TrophyCount["kind"]>();
  for (const row of rows) {
    const kind = challengeTrophy(row);
    if (kind !== null) {
      won.set(row.challengeId, kind);
    }
  }
  const counts = new Map<TrophyCount["kind"], number>();
  for (const kind of won.values()) {
    counts.set(kind, (counts.get(kind) ?? 0) + 1);
  }
  return [...counts]
    .map(([kind, count]) => ({ kind, count }))
    .toSorted((a, b) => b.count - a.count || a.kind.localeCompare(b.kind));
}

interface Figures {
  readonly rows: readonly ResultRow[];
  readonly ran: readonly ActiveProgram[];
}

function leaderOf({ lifter, me, shares }: Person, { rows, ran }: Figures): Leader {
  const from = firstWeek(lifter.today);
  return {
    athlete_id: lifter.id,
    display_name: lifter.athlete.display_name,
    me,
    trophies: challengesWon(rows),
    weeks: shares.days ? weeksFinished(lifter, ran, { from, weeks: LEADER_WEEKS }) : null,
    new_bests: shares.workouts && shares.strength ? newBestsIn(lifter, { from, to: lifter.today }) : null,
  };
}

/** The leaderboard. With no friends it is empty. */
export async function friendLeaderboard(deps: Deps, caller: Caller): Promise<FriendLeaderboard> {
  const friendIds = await friendIdsOf(deps, caller);
  const utc = localDate(deps.now(), "UTC");
  // A day either side of UTC's covers everyone's own today.
  const from = firstWeek(addDays(utc, -1));
  if (friendIds.length === 0) {
    return { from: firstWeek(utc), people: [], records: [], bests: [] };
  }
  const ids: AthleteID[] = [caller.athleteId, ...friendIds];
  const [people, results, ran, runs] = await Promise.all([
    peopleOf(deps, caller, { friendIds }),
    deps.db.select().from(challengeResults).where(inArray(challengeResults.athleteId, ids)),
    programsSince(deps, caller, { friendIds, from }),
    runsBetween(deps, caller, { others: friendIds, days: { from, to: addDays(utc, 1) } }),
  ]);
  const today = people.find((person) => person.me)?.lifter.today ?? utc;
  const first = firstWeek(today);
  return {
    from: first,
    people: people
      .map((person) =>
        leaderOf(person, {
          rows: results.filter((row) => row.athleteId === person.lifter.id),
          ran: ran.get(person.lifter.id) ?? [],
        }),
      )
      .toSorted((a, b) => Number(b.me) - Number(a.me) || a.display_name.localeCompare(b.display_name)),
    records: recordsOf(people, { from: first, runs }),
    bests: latestBests(people, first),
  };
}
