// Where each side of a race on one lift starts: the best est. max in the 12
// weeks before it, the level then and how long the lift has been logged.
// A side with no hard set in them has no start yet: their first hard workout in
// the race becomes it (duelScore), so any lift can be raced on.
import type { AthleteID } from "@topset/schema/ids.ts";
import { qualifyingBest } from "@topset/training/challengeScore.ts";
import { addDays, daysBetween } from "@topset/training/weeks.ts";
import type { Caller, Deps } from "./caller.ts";
import { exerciseById } from "./catalog.ts";
import { GAIN_DAYS } from "@topset/training/liftStrength.ts";
import type { ChallengeRow, MemberRow } from "./friendChallengeLoad.ts";
import { levelOf } from "./friendFigures.ts";
import type { Lifter } from "./friendFigures.ts";
import { loadLifters } from "./friendLoad.ts";

const DUEL_START_RPE = 8;

/** Whether a race can be on a lift: any in the catalog done for weight and reps. */
export const isRaceLift = (exerciseId: string): boolean => exerciseById(exerciseId)?.tracking === "weight_reps";

/** The best est. max from hard sets in the 12 weeks before a day; null with none. */
function bestBefore(lifter: Lifter, exerciseId: string, startsOn: string): number | null {
  const from = addDays(startsOn, -GAIN_DAYS);
  const before = (lifter.history.get(exerciseId) ?? []).filter((e) => e.local_date < startsOn && e.local_date >= from);
  return qualifyingBest(before, DUEL_START_RPE);
}

/**
 * What a member's gain counts from. A duel that starts days after the yes can
 * see its lifter get stronger first, and that is their start, not a gain in it.
 * 0 is no start yet.
 */
export function duelSide(challenge: ChallengeRow, member: MemberRow, lifter: Lifter) {
  const fixed = member.startLb ?? 0;
  const before =
    challenge.starts === "dates" ? bestBefore(lifter, challenge.exerciseId ?? "", challenge.startsOn) : null;
  return { startLb: Math.max(fixed, before ?? 0), level: member.level, monthsLogged: member.monthsLogged ?? 0 };
}

/** Each side's start, level and months of logging the lift. */
export async function duelStarts(
  deps: Deps,
  caller: Caller,
  challenge: { exerciseId: string; startsOn: string; others: readonly AthleteID[] },
) {
  const lifters = await loadLifters(deps, caller, { friendIds: [...challenge.others], appOnly: true });
  return lifters.map((lifter) => {
    const first = lifter.history.get(challenge.exerciseId)?.[0]?.local_date ?? lifter.today;
    return {
      athleteId: lifter.id,
      startLb: bestBefore(lifter, challenge.exerciseId, challenge.startsOn),
      level: levelOf(lifter, challenge.exerciseId),
      monthsLogged: Math.floor(daysBetween(first, lifter.today) / 30),
    };
  });
}
