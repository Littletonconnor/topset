// Where each side of a race on one lift starts: the best est. max in the 12
// weeks before it, the level then and how long the lift has been logged.
// A side with too few hard sets lately has no start, and can't race on it.
import type { AthleteID } from "@topset/schema/ids.ts";
import { qualifyingBest } from "@topset/training/challengeScore.ts";
import { addDays, daysBetween } from "@topset/training/weeks.ts";
import type { Caller, Deps } from "./caller.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { GAIN_DAYS } from "@topset/training/liftStrength.ts";
import type { ChallengeRow, MemberRow } from "./friendChallengeLoad.ts";
import { levelOf } from "./friendFigures.ts";
import type { Lifter } from "./friendFigures.ts";
import { loadLifters } from "./friendLoad.ts";

/** A duel lift must have been logged this often in the last 8 weeks by everyone in it. */
const DUEL_MIN_SESSIONS = 3;
const DUEL_RECENT_DAYS = 56;
const DUEL_START_RPE = 8;

/** The best est. max from hard sets in the 12 weeks before a day. */
function bestBefore(lifter: Lifter, exerciseId: string, startsOn: string): number | null {
  const from = addDays(startsOn, -GAIN_DAYS);
  const before = (lifter.history.get(exerciseId) ?? []).filter((e) => e.local_date < startsOn && e.local_date >= from);
  return qualifyingBest(before, DUEL_START_RPE);
}

/** The best est. max a lifter starts from on a day; null when they haven't trained the lift hard enough lately. */
export function duelStartLb(lifter: Lifter, exerciseId: string, startsOn: string): number | null {
  const exposures = lifter.history.get(exerciseId) ?? [];
  const recent = exposures.filter((e) => e.local_date >= addDays(lifter.today, -DUEL_RECENT_DAYS));
  return recent.length >= DUEL_MIN_SESSIONS ? bestBefore(lifter, exerciseId, startsOn) : null;
}

/**
 * What a member's gain counts from. A duel that starts days after the yes can
 * see its lifter get stronger first, and that is their start, not a gain in it.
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
      startLb: duelStartLb(lifter, challenge.exerciseId, challenge.startsOn),
      level: levelOf(lifter, challenge.exerciseId),
      monthsLogged: Math.floor(daysBetween(first, lifter.today) / 30),
    };
  });
}

/** Who has to train the lift more before a challenge on it. */
const WHO = ["You", "You both"];

/** Why these lifters can't race on the lift, or null. */
export function duelRefusal(starts: readonly { readonly startLb: number | null }[]): Failure | null {
  return starts.every((start) => start.startLb !== null)
    ? null
    : failure("not_allowed", {
        message: `${WHO[starts.length - 1] ?? "You all"} need 3 workouts with this lift in the last 8 weeks, with a set that left 2 reps or fewer.`,
        fix: "Pick a lift everyone trains often.",
      });
}
