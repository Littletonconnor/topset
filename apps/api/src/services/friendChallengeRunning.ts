// What a lifter already has going: whether the same people have a challenge of
// a kind on, so nobody is asked twice, and how many leagues they are in. A challenge with one friend never stops one with several.
import { and, eq, gte, inArray, isNull, lte, ne } from "drizzle-orm";
import type { ChallengeKind } from "@topset/schema/challenges.ts";
import type { AthleteID, ChallengeID } from "@topset/schema/ids.ts";
import { athletes } from "../db/athletes.ts";
import { challengeMembers, challenges } from "../db/challenges.ts";
import type { Caller, Deps } from "./caller.ts";
import { localDate } from "./periods.ts";

export const LEAGUES_MAX = 3;

export async function todayOf(deps: Deps, caller: Caller): Promise<string> {
  const [row] = await deps.db.select({ tz: athletes.tz }).from(athletes).where(eq(athletes.id, caller.athleteId));
  return localDate(deps.now(), row?.tz ?? "UTC");
}

interface Asked {
  readonly friends: readonly AthleteID[];
  readonly kind: ChallengeKind;
  readonly except: ChallengeID;
  /** The days it would run. */
  readonly span: { readonly from: string; readonly to: string };
}

/** A running challenge, or an invite not yet run out, of this kind between just these people on any of the same days, other than `except`. */
export async function alreadyRunning(deps: Deps, caller: Caller, asked: Asked): Promise<boolean> {
  const today = await todayOf(deps, caller);
  const mine = await deps.db
    .select({ id: challenges.id, until: challenges.invitedUntil })
    .from(challengeMembers)
    .innerJoin(challenges, eq(challenges.id, challengeMembers.challengeId))
    .where(
      and(
        eq(challengeMembers.athleteId, caller.athleteId),
        inArray(challengeMembers.state, ["invited", "joined"]),
        eq(challenges.kind, asked.kind),
        ne(challenges.id, asked.except),
        isNull(challenges.pausedBy),
        gte(challenges.endsOn, asked.span.from > today ? asked.span.from : today),
        lte(challenges.startsOn, asked.span.to),
      ),
    );
  if (mine.length === 0) {
    return false;
  }
  const ids = mine.map((row) => row.id);
  const members = await deps.db.select().from(challengeMembers).where(inArray(challengeMembers.challengeId, ids));
  const friends = new Set(asked.friends);
  return mine.some((row) => {
    const others = members.filter((m) => m.challengeId === row.id && m.athleteId !== caller.athleteId);
    const same = others.length === friends.size && others.every((m) => friends.has(m.athleteId));
    const joined = members.filter((m) => m.challengeId === row.id && m.state === "joined").length;
    const open = others.some((m) => m.state === "invited" || m.state === "joined");
    // An invite still waiting blocks a second one; once it runs out, only a challenge two people joined does.
    return same && open && (joined >= 2 || row.until > deps.now());
  });
}

export async function leaguesOf(deps: Deps, caller: Caller): Promise<number> {
  const today = await todayOf(deps, caller);
  const rows = await deps.db
    .select({ id: challenges.id })
    .from(challengeMembers)
    .innerJoin(challenges, eq(challenges.id, challengeMembers.challengeId))
    .where(
      and(
        eq(challengeMembers.athleteId, caller.athleteId),
        eq(challengeMembers.state, "joined"),
        eq(challenges.kind, "league"),
        isNull(challenges.pausedBy),
        gte(challenges.endsOn, today),
      ),
    );
  return rows.length;
}
