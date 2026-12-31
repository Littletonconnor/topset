// The runs a fastest mile is read from, with their splits. Only that challenge
// and the leaderboard need splits, so only they read them.
import { and, gte, inArray, lte, ne } from "drizzle-orm";
import type { AthleteID } from "@topset/schema/ids.ts";
import type { RunInput } from "@topset/training/runRecords.ts";
import { sessionExercises, sessions, sets } from "../db/sessions.ts";
import type { Caller, Deps } from "./caller.ts";
import type { ChallengeRow, MemberRow } from "./friendChallengeLoad.ts";
import { isRunSet, ofItsExercise, ofItsSession } from "./runSets.ts";

type Run = Pick<RunInput, "local_date" | "splits"> & { metres: number; seconds: number };

interface Days {
  readonly from: string;
  readonly to: string;
}

/** Each finished run's sets between two days, imports left out as in every challenge. */
async function rowsOf(deps: Deps, caller: Caller, { others, days }: { others: readonly AthleteID[]; days: Days }) {
  return deps.db
    .select({
      athleteId: sets.athleteId,
      entryId: sessionExercises.id,
      localDate: sessions.localDate,
      run: sessionExercises.run,
      metres: sets.distanceM,
      seconds: sets.durationS,
    })
    .from(sets)
    .innerJoin(sessionExercises, ofItsExercise)
    .innerJoin(sessions, ofItsSession)
    .where(
      and(
        inArray(sessions.athleteId, [caller.athleteId, ...others]),
        isRunSet,
        ne(sessions.source, "import"),
        gte(sessions.localDate, days.from),
        lte(sessions.localDate, days.to),
      ),
    );
}

/** Each lifter's runs, one for each run in a workout. */
function runsIn(rows: Awaited<ReturnType<typeof rowsOf>>): Map<AthleteID, RunInput[]> {
  const byLifter = new Map<AthleteID, Map<string, Run>>();
  for (const { athleteId, entryId, localDate, run, metres, seconds } of rows) {
    const own = byLifter.get(athleteId) ?? new Map<string, Run>();
    byLifter.set(athleteId, own);
    const splits = (run?.splits ?? []).map((split) => ({ metres: split.meters, seconds: split.seconds }));
    const entry = own.get(entryId) ?? { local_date: localDate, metres: 0, seconds: 0, splits };
    entry.metres += metres ?? 0;
    entry.seconds += seconds ?? 0;
    own.set(entryId, entry);
  }
  return new Map([...byLifter].map(([id, runs]) => [id, [...runs.values()]]));
}

/** Each lifter's runs between two days, with their splits. */
export const runsBetween = async (
  deps: Deps,
  caller: Caller,
  scope: { others: readonly AthleteID[]; days: Days },
): Promise<Map<AthleteID, RunInput[]>> => runsIn(await rowsOf(deps, caller, scope));

/** Everyone's runs on the days of the fastest miles they are in; reads nothing without one. */
export async function mileRuns(
  deps: Deps,
  caller: Caller,
  world: { readonly challenges: readonly ChallengeRow[]; readonly members: readonly MemberRow[] },
): Promise<Map<AthleteID, RunInput[]>> {
  const miles = world.challenges.filter((c) => c.kind === "fastest_mile");
  const from = miles.map((c) => c.startsOn).toSorted()[0];
  const to = miles
    .map((c) => c.endsOn)
    .toSorted()
    .at(-1);
  if (from === undefined || to === undefined) {
    return new Map();
  }
  const ids = new Set(miles.map((c) => c.id));
  const others = world.members.filter((m) => ids.has(m.challengeId) && m.state === "joined").map((m) => m.athleteId);
  return runsBetween(deps, caller, { others, days: { from, to } });
}
