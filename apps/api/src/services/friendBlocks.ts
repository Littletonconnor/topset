// Who blocked whom, and what it keeps apart: neither finds the other, adds the
// other or sees the other in a challenge with several friends. A block is never
// announced, so nothing here says which of the two made it.
import { and, desc, eq, inArray, or } from "drizzle-orm";
import type { BlockedLifter } from "@topset/schema/friends.ts";
import type { AthleteID } from "@topset/schema/ids.ts";
import { athletes } from "../db/athletes.ts";
import { friendBlocks } from "../db/friends.ts";
import type { Caller, Deps } from "./caller.ts";
import { shortName } from "./firstName.ts";

/** Whether the caller blocked the other lifter, or the other blocked the caller. */
export async function isBlockedBetween(deps: Deps, caller: Caller, other: AthleteID): Promise<boolean> {
  const [a, b] = [caller.athleteId, other];
  const [row] = await deps.db
    .select({ id: friendBlocks.athleteId })
    .from(friendBlocks)
    .where(
      or(
        and(eq(friendBlocks.athleteId, a), eq(friendBlocks.blockedId, b)),
        and(eq(friendBlocks.athleteId, b), eq(friendBlocks.blockedId, a)),
      ),
    )
    .limit(1);
  return row !== undefined;
}

/** Everyone kept apart from the caller, whichever of them made the block. */
export async function keptApartFrom(deps: Deps, caller: Caller): Promise<Set<AthleteID>> {
  const me = caller.athleteId;
  const rows = await deps.db
    .select({ by: friendBlocks.athleteId, blocked: friendBlocks.blockedId })
    .from(friendBlocks)
    .where(or(eq(friendBlocks.athleteId, me), eq(friendBlocks.blockedId, me)));
  return new Set(rows.map((row) => (row.by === me ? row.blocked : row.by)));
}

/** The lifters the caller blocked, newest first, by short name: some were only ever a name in Find people. */
export async function blockedBy(deps: Deps, caller: Caller): Promise<BlockedLifter[]> {
  const rows = await deps.db
    .select({ id: friendBlocks.blockedId, name: athletes.displayName })
    .from(friendBlocks)
    .innerJoin(athletes, eq(athletes.id, friendBlocks.blockedId))
    .where(eq(friendBlocks.athleteId, caller.athleteId))
    .orderBy(desc(friendBlocks.createdAt), friendBlocks.blockedId);
  return rows.map(({ id, name }) => ({ athlete_id: id, display_name: shortName(name) }));
}

/**
 * Of the friends the caller asks to one challenge, those who blocked another in it. They are not asked, and the
 * one who asked sees no answer, so nobody learns of the block. Two who blocked each other leave one asked.
 */
export async function keptOutOf(deps: Deps, caller: Caller, asked: readonly AthleteID[]): Promise<Set<AthleteID>> {
  const inIt = [caller.athleteId, ...asked];
  const rows =
    asked.length < 2
      ? []
      : await deps.db
          .select({ by: friendBlocks.athleteId, blocked: friendBlocks.blockedId })
          .from(friendBlocks)
          .where(and(inArray(friendBlocks.athleteId, inIt), inArray(friendBlocks.blockedId, inIt)))
          .orderBy(friendBlocks.createdAt, friendBlocks.athleteId);
  const out = new Set<AthleteID>();
  for (const { by, blocked } of rows) {
    if (!out.has(blocked)) {
      out.add(by);
    }
  }
  return out;
}
