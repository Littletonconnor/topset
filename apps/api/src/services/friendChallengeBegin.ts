// When a challenge begins: once everyone asked has answered, or once the
// invite runs out, with whoever is in by then. Until then nobody has a score. One
// whose first day went by while it waited moves to the day it begins and keeps
// its length, so nobody loses days to a late answer. Worked out on read from when
// the last answer came, so it needs no scheduled job.
import { and, eq, isNull } from "drizzle-orm";
import { addDays, daysBetween } from "@topset/training/weeks.ts";
import { challenges } from "../db/challenges.ts";
import type { Caller, Deps } from "./caller.ts";
import { firstDay, lastDay } from "./friendChallengeDates.ts";
import type { ChallengeRow, ChallengeWorld, MemberRow } from "./friendChallengeLoad.ts";
import { rivalKind } from "./friendChallengePast.ts";
import { fixStarts } from "./friendFixStarts.ts";
import { localDate } from "./periods.ts";

/** Whether it still waits for answers. Leagues and goals never do: they begin with the first yes. */
export const isWaiting = (challenge: Pick<ChallengeRow, "kind" | "begunAt">): boolean =>
  rivalKind(challenge) && challenge.begunAt === null;

/** The days it runs when it begins on `today`. */
function daysFrom(
  challenge: Pick<ChallengeRow, "kind" | "starts" | "startsOn" | "endsOn" | "daysFixed">,
  today: string,
): { startsOn: string; endsOn: string } {
  const { kind, starts, startsOn, endsOn, daysFixed } = challenge;
  if (daysFixed || startsOn >= today) {
    return { startsOn, endsOn };
  }
  const length = daysBetween(startsOn, endsOn);
  if (starts === "dates") {
    return { startsOn: today, endsOn: addDays(today, length) };
  }
  const from = firstDay(kind, starts, today);
  return { startsOn: from, endsOn: lastDay(kind, from, Math.round((length + 1) / 7)) };
}

/** The days it runs: for one still waiting, the ones it would have if it began today. */
export const daysOn = (challenge: ChallengeRow, today: string): { startsOn: string; endsOn: string } =>
  isWaiting(challenge) ? daysFrom(challenge, today) : challenge;

/** When it began, or null while it waits for someone or has nobody to begin with. */
export function begins(
  challenge: ChallengeRow,
  members: readonly Pick<MemberRow, "athleteId" | "state" | "updatedAt">[],
  clock: { readonly now: Date; readonly today: string },
): Date | null {
  if (!isWaiting(challenge) || challenge.pausedBy !== null || members.filter((m) => m.state === "joined").length < 2) {
    return null;
  }
  const { invitedUntil } = challenge;
  if (!members.some((m) => m.state === "invited")) {
    // An answer is the last thing to change the row of anyone who was asked.
    const answers = members.filter((m) => m.athleteId !== challenge.athleteId).map((m) => m.updatedAt.getTime());
    return new Date(Math.min(Math.max(...answers), invitedUntil.getTime()));
  }
  if (invitedUntil <= clock.now) {
    return invitedUntil;
  }
  // Fixed days can run out before the invite does, and what was done on them still counts.
  return challenge.daysFixed && challenge.endsOn < clock.today ? clock.now : null;
}

/** Begins every challenge that is due to, and says whether any did. */
export async function beginDue(
  deps: Deps,
  caller: Caller,
  world: Pick<ChallengeWorld, "challenges" | "members" | "people">,
): Promise<boolean> {
  const now = deps.now();
  const due = world.challenges.flatMap((challenge) => {
    const tz = world.people.get(challenge.athleteId)?.tz ?? "UTC";
    const members = world.members.filter((m) => m.challengeId === challenge.id);
    const begunAt = begins(challenge, members, { now, today: localDate(now, tz) });
    return begunAt === null ? [] : [{ challenge, members, begunAt, days: daysFrom(challenge, localDate(begunAt, tz)) }];
  });
  await Promise.all(
    due.map(async ({ challenge, members, begunAt, days }) => {
      const begun = await deps.db
        .update(challenges)
        .set({ ...days, begunAt })
        .where(and(eq(challenges.id, challenge.id), isNull(challenges.begunAt)))
        .returning({ id: challenges.id });
      if (begun.length > 0 && days.startsOn !== challenge.startsOn) {
        const who = members.filter((m) => m.state === "joined").map((m) => m.athleteId);
        // Everyone could race on the lift when they said yes, so a refusal now leaves the starts from then.
        await fixStarts(deps, caller, { challenge, startsOn: days.startsOn, who });
      }
    }),
  );
  return due.length > 0;
}
