// What a duel or an evened miles duel is judged from, fixed as each side starts:
// their best est. max and level, or their usual week. Each yes fixes the lifter's own, the
// first fixes the one who asked too, and one that begins later than planned fixes everyone's again.
import { and, eq } from "drizzle-orm";
import type { AthleteID } from "@topset/schema/ids.ts";
import { USUAL_WEEKS, usualWeek } from "@topset/training/milesScore.ts";
import { addDays } from "@topset/training/weeks.ts";
import { challengeMembers } from "../db/challenges.ts";
import type { Caller, Deps } from "./caller.ts";
import type { Failure } from "./failures.ts";
import type { ChallengeRow } from "./friendChallengeLoad.ts";
import { duelRefusal, duelStarts } from "./friendDuelStarts.ts";
import { loadLifters } from "./friendLoad.ts";

export interface Starting {
  readonly challenge: ChallengeRow;
  readonly startsOn: string;
  /** Everyone whose start is fixed. */
  readonly who: readonly AthleteID[];
}

const place = (challenge: ChallengeRow, id: AthleteID) =>
  and(eq(challengeMembers.athleteId, id), eq(challengeMembers.challengeId, challenge.id));

const besides = (caller: Caller, who: readonly AthleteID[]) => who.filter((id) => id !== caller.athleteId);

/** Fixes the starts of a duel, or refuses when a side has no recent heavy set. */
async function fixDuelStarts(deps: Deps, caller: Caller, starting: Starting): Promise<Failure | null> {
  const { challenge, startsOn, who } = starting;
  const duel = { exerciseId: challenge.exerciseId ?? "", startsOn, others: besides(caller, who) };
  // Whoever is reading may not be in it.
  const starts = (await duelStarts(deps, caller, duel)).filter((start) => who.includes(start.athleteId));
  const problem = duelRefusal(starts);
  if (problem !== null) {
    return problem;
  }
  await Promise.all(
    starts.map((start) =>
      deps.db
        .update(challengeMembers)
        .set({ startLb: start.startLb, level: start.level, monthsLogged: start.monthsLogged })
        .where(place(challenge, start.athleteId)),
    ),
  );
  return null;
}

/** Whether everyone's usual week counts: an evened miles duel, a head start, or the legs of a relay. */
const readsUsualWeek = ({ kind, even, headStart }: ChallengeRow) =>
  kind === "relay" || (kind === "miles" && (even || headStart));

/** Fixes each side's usual week: the 4 weeks before it starts. */
async function fixUsualWeeks(deps: Deps, caller: Caller, starting: Starting) {
  const { challenge, startsOn, who } = starting;
  const loaded = await loadLifters(deps, caller, { friendIds: besides(caller, who), appOnly: true });
  const lifters = loaded.filter((lifter) => who.includes(lifter.id));
  const before = { from: addDays(startsOn, -USUAL_WEEKS * 7), to: addDays(startsOn, -1) };
  await Promise.all(
    lifters.map((lifter) =>
      deps.db
        .update(challengeMembers)
        .set({ usualM: usualWeek(lifter.moved, before) })
        .where(place(challenge, lifter.id)),
    ),
  );
}

/** Fixes what a duel, a miles duel or a relay is judged from; the other kinds need nothing. */
export async function fixStarts(deps: Deps, caller: Caller, starting: Starting): Promise<Failure | null> {
  if (starting.challenge.kind === "duel") {
    return fixDuelStarts(deps, caller, starting);
  }
  if (readsUsualWeek(starting.challenge)) {
    await fixUsualWeeks(deps, caller, starting);
  }
  return null;
}
