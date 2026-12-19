// Cheers (RFC 0030, part 5): one tap on a friend's finished workout. A cheer
// is who cheered which workout, with no text. Only a friend who shares their
// workouts can be cheered, and only on a workout they finished.
import { and, eq, inArray, isNull } from "drizzle-orm";
import type { Cheerer } from "@topset/schema/friends.ts";
import type { AthleteID, SessionID } from "@topset/schema/ids.ts";
import type { z } from "zod";
import { athletes } from "../db/athletes.ts";
import { cheers } from "../db/friends.ts";
import { sessions } from "../db/sessions.ts";
import type { Caller, Deps } from "./caller.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { areFriends, sharingOf } from "./friendships.ts";
import { writeMeta } from "./rows.ts";

export interface CheerTarget {
  readonly owner: AthleteID;
  readonly sessionId: SessionID;
}

const notFound = (): Failure =>
  failure("not_found", {
    message: "That workout isn't one you can cheer.",
    fix: "Pull to refresh the Friends tab; your friend may have changed what they share.",
  });

async function cheerable(deps: Deps, caller: Caller, target: CheerTarget): Promise<boolean> {
  if (!(await areFriends(deps, caller, target.owner))) {
    return false;
  }
  const shares = (await sharingOf(deps, caller, [target.owner])).get(target.owner);
  if (shares?.workouts !== true) {
    return false;
  }
  const [row] = await deps.db
    .select({ id: sessions.id })
    .from(sessions)
    .where(
      and(
        eq(sessions.athleteId, target.owner),
        eq(sessions.id, target.sessionId),
        eq(sessions.status, "completed"),
        isNull(sessions.deletedAt),
      ),
    );
  return row !== undefined;
}

/** Cheers a friend's workout. Cheering it again changes nothing. */
export async function cheerWorkout(deps: Deps, caller: Caller, target: CheerTarget): Promise<Failure | null> {
  if (!(await cheerable(deps, caller, target))) {
    return notFound();
  }
  const now = deps.now();
  await deps.db
    .insert(cheers)
    .values({ ...writeMeta(caller, now), ownerId: target.owner, sessionId: target.sessionId, cheeredAt: now })
    .onConflictDoNothing();
  return null;
}

/** Takes the caller's cheer back, if there was one. */
export async function uncheerWorkout(deps: Deps, caller: Caller, target: CheerTarget): Promise<void> {
  await deps.db
    .delete(cheers)
    .where(
      and(
        eq(cheers.athleteId, caller.athleteId),
        eq(cheers.ownerId, target.owner),
        eq(cheers.sessionId, target.sessionId),
      ),
    );
}

/** The key cheersOn answers by: session ids come from each phone, so one is unique only within its owner. */
export const cheerKey = (target: CheerTarget): string => `${target.owner}:${target.sessionId}`;

/**
 * Who cheered each of these workouts, oldest cheer first, by cheerKey. Only
 * cheers from `visible` lifters count: the reader and their friends, so a
 * stranger's name never reaches the reader.
 */
export async function cheersOn(
  deps: Deps,
  caller: Caller,
  on: { targets: readonly CheerTarget[]; visible: ReadonlySet<AthleteID> },
): Promise<Map<string, z.infer<typeof Cheerer>[]>> {
  const { targets } = on;
  const visible = new Set([caller.athleteId, ...on.visible]);
  const rows =
    targets.length === 0
      ? []
      : await deps.db
          .select({
            owner: cheers.ownerId,
            sessionId: cheers.sessionId,
            id: cheers.athleteId,
            name: athletes.displayName,
          })
          .from(cheers)
          .innerJoin(athletes, eq(athletes.id, cheers.athleteId))
          .where(
            and(
              inArray(cheers.ownerId, [...new Set(targets.map((target) => target.owner))]),
              inArray(
                cheers.sessionId,
                targets.map((target) => target.sessionId),
              ),
            ),
          )
          .orderBy(cheers.cheeredAt);
  const byWorkout = new Map<string, z.infer<typeof Cheerer>[]>();
  for (const row of rows.filter((each) => visible.has(each.id))) {
    const key = cheerKey(row);
    byWorkout.set(key, [...(byWorkout.get(key) ?? []), { athlete_id: row.id, display_name: row.name }]);
  }
  return byWorkout;
}
