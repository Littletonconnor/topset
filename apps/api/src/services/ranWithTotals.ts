// Runs together this month between the reader and one friend, for the
// friend's page (RFC 0030, part 10): the runs both said yes to, and the
// reader's distance on them.
import { and, eq, or } from "drizzle-orm";
import type { AthleteID, SessionID } from "@topset/schema/ids.ts";
import { ranWith } from "../db/ranWith.ts";
import type { Caller, Deps } from "./caller.ts";
import { runTotals } from "./ranWithRuns.ts";

/** Runs together in `month` ("2026-12") and the reader's metres on them; null before any. */
export async function togetherThisMonth(
  deps: Deps,
  caller: Caller,
  pair: { friendId: AthleteID; month: string },
): Promise<{ runs: number; metres: number } | null> {
  const me = caller.athleteId;
  const rows = await deps.db
    .select()
    .from(ranWith)
    .where(
      and(
        eq(ranWith.state, "yes"),
        or(
          and(eq(ranWith.athleteId, me), eq(ranWith.friendId, pair.friendId)),
          and(eq(ranWith.athleteId, pair.friendId), eq(ranWith.friendId, me)),
        ),
      ),
    );
  const mine = rows.flatMap((r): SessionID[] => {
    const id = r.athleteId === me ? r.sessionId : r.friendSessionId;
    return id === null ? [] : [id];
  });
  if (mine.length === 0) {
    return null;
  }
  const runs = (await runTotals(deps, caller, { athleteIds: [], sessionIds: mine })).filter(
    (run) => run.athleteId === me && run.localDate.startsWith(pair.month),
  );
  return runs.length === 0 ? null : { runs: runs.length, metres: runs.reduce((sum, run) => sum + run.metres, 0) };
}
