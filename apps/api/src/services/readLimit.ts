// The per-connection read limit: 60 reads a minute, as a token bucket kept on
// the connection's row. It holds up to a minute's reads and refills one a
// second, so a burst of 60 is fine and a loop that never stops is slowed to
// one read a second. One UPDATE per read; parallel reads queue on the row lock
// and each sees the tokens the others took.
import { and, eq, sql } from "drizzle-orm";
import { aiConnections } from "../db/connections.ts";
import type { Caller, Deps } from "./caller.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";

export const READS_PER_MINUTE = 60;

/** The tokens the bucket holds at `now`: full on a first read, else topped up for the time since the last. */
function availableAt(now: Date, perMinute: number) {
  const elapsed = sql`greatest(0, extract(epoch from (${now.toISOString()}::timestamptz - ${aiConnections.readsRefilledAt})))`;
  return sql<number>`(case when ${aiConnections.readsRefilledAt} is null then ${perMinute}::float8
    else least(${perMinute}::float8, ${aiConnections.readTokens} + ${elapsed} * ${perMinute / 60}::float8) end)`;
}

/**
 * Takes one read from the caller's connection, or says how long to wait. The
 * lifter in the app has no connection and no limit.
 */
export async function readLimited(
  deps: Deps,
  caller: Caller,
  limit: { readonly perMinute: number },
): Promise<Failure | null> {
  const { connection } = caller;
  if (connection === null) {
    return null;
  }
  const now = deps.now();
  const available = availableAt(now, limit.perMinute);
  const owned = and(eq(aiConnections.athleteId, caller.athleteId), eq(aiConnections.id, connection.connectionId));
  const taken = await deps.db
    .update(aiConnections)
    .set({ readTokens: sql`${available} - 1`, readsRefilledAt: now })
    .where(and(owned, sql`${available} >= 1`))
    .returning({ left: aiConnections.readTokens });
  if (taken.length > 0) {
    return null;
  }
  const [row] = await deps.db.select({ available }).from(aiConnections).where(owned);
  const waitS = Math.max(1, Math.ceil(((1 - (row?.available ?? 0)) * 60) / limit.perMinute));
  return failure(
    "rate_limited",
    {
      message: `More than ${limit.perMinute} reads in a minute.`,
      fix: "Wait details.retry_after_s seconds, then call again. Ask for more in one call: a longer period, or detail.",
    },
    { retry_after_s: waitS },
  );
}
