// Ran with a friend (RFC 0030, part 10): the runner names friends on a run,
// each gets one ask, and a yes links the friend's own run that started within
// 30 minutes, or adds one to their log with the same distance and time. The
// link shows on both runs once both said yes; either can remove it.
import { and, eq, gte, inArray, or } from "drizzle-orm";
import type { RanWithAsk, RanWithLink, RunsTogether } from "@topset/schema/ranWith.ts";
import { RanWithID } from "@topset/schema/ids.ts";
import type { AthleteID, SessionID } from "@topset/schema/ids.ts";
import { athletes } from "../db/athletes.ts";
import { ranWith } from "../db/ranWith.ts";
import type { Caller, Deps } from "./caller.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { friendIdsOf } from "./friendships.ts";
import { newId } from "./ids.ts";
import { runTotals, runsNear } from "./ranWithRuns.ts";
import type { RunTotals } from "./ranWithRuns.ts";
import { writeMeta } from "./rows.ts";

const YEAR_MS = 365 * 86_400_000;
type Row = typeof ranWith.$inferSelect;

const noRun = (): Failure => failure("not_found", { message: "That run isn't in your log.", fix: "Pull to refresh." });

async function namesOf(deps: Deps, ids: readonly AthleteID[]): Promise<Map<AthleteID, string>> {
  if (ids.length === 0) {
    return new Map();
  }
  const rows = await deps.db
    .select({ id: athletes.id, name: athletes.displayName })
    .from(athletes)
    .where(inArray(athletes.id, [...ids]));
  return new Map(rows.map((row) => [row.id, row.name]));
}

/** The caller's own run, or null. */
async function ownRun(deps: Deps, caller: Caller, sessionId: SessionID): Promise<RunTotals | null> {
  const [run] = await runTotals(deps, caller, { athleteIds: [], sessionIds: [sessionId] });
  return run?.athleteId === caller.athleteId ? run : null;
}

/** Friends whose own run started within 30 minutes of the caller's, nearest first. */
export async function runNearby(deps: Deps, caller: Caller, sessionId: SessionID): Promise<AthleteID[] | Failure> {
  const run = await ownRun(deps, caller, sessionId);
  if (run === null) {
    return noRun();
  }
  const near = await runsNear(deps, caller, { athleteIds: await friendIdsOf(deps, caller), run });
  return [...new Set(near.map((r) => r.athleteId))];
}

/** Asks each friend once whether they ran this run with the caller. */
export async function askRanWith(
  deps: Deps,
  caller: Caller,
  ask: { sessionId: SessionID; friendIds: readonly AthleteID[] },
): Promise<Failure | null> {
  if ((await ownRun(deps, caller, ask.sessionId)) === null) {
    return noRun();
  }
  const friends = new Set(await friendIdsOf(deps, caller));
  if (!ask.friendIds.every((id) => friends.has(id))) {
    return failure("not_found", { message: "Only friends can be named on a run.", fix: "Add them as a friend first." });
  }
  const meta = writeMeta(caller, deps.now());
  const asked = (friendId: AthleteID) => ({
    ...meta,
    id: newId("rnw", RanWithID),
    sessionId: ask.sessionId,
    friendId,
    state: "asked" as const,
  });
  await deps.db
    .insert(ranWith)
    .values([...new Set(ask.friendIds)].map(asked))
    .onConflictDoNothing();
  return null;
}

async function asksOf(deps: Deps, caller: Caller, rows: readonly Row[]): Promise<RanWithAsk[]> {
  const waiting = rows.filter((r) => r.friendId === caller.athleteId && r.state === "asked");
  const runs = await runTotals(deps, caller, {
    athleteIds: waiting.map((r) => r.athleteId),
    sessionIds: waiting.map((r) => r.sessionId),
  });
  const names = await namesOf(
    deps,
    waiting.map((r) => r.athleteId),
  );
  const asks = await Promise.all(
    waiting.map(async (row) => {
      const run = runs.find((r) => r.athleteId === row.athleteId && r.sessionId === row.sessionId);
      if (run === undefined) {
        return null;
      }
      const [match] = await runsNear(deps, caller, { athleteIds: [caller.athleteId], run });
      return {
        id: row.id,
        from_id: row.athleteId,
        from_name: names.get(row.athleteId) ?? "",
        local_date: run.localDate,
        metres: run.metres,
        seconds: run.seconds,
        match: match?.sessionId ?? null,
      };
    }),
  );
  return asks.filter((ask) => ask !== null).toSorted((a, b) => b.local_date.localeCompare(a.local_date));
}

/** Asks waiting on the caller, and who the caller ran with on their own runs of the last year. */
export async function getRunsTogether(deps: Deps, caller: Caller): Promise<RunsTogether> {
  const rows = await deps.db
    .select()
    .from(ranWith)
    .where(
      and(
        or(eq(ranWith.athleteId, caller.athleteId), eq(ranWith.friendId, caller.athleteId)),
        gte(ranWith.createdAt, new Date(deps.now().getTime() - YEAR_MS)),
      ),
    );
  const friends = new Set(await friendIdsOf(deps, caller));
  const live = rows.filter((r) => friends.has(r.athleteId === caller.athleteId ? r.friendId : r.athleteId));
  const names = await namesOf(deps, [...new Set(live.flatMap((r) => [r.athleteId, r.friendId]))]);
  const links: RanWithLink[] = live.flatMap((row) => {
    const mine = row.athleteId === caller.athleteId;
    const sessionId = mine ? row.sessionId : row.friendSessionId;
    if (row.state === "no" || sessionId === null || (!mine && row.state !== "yes")) {
      return [];
    }
    const other = mine ? row.friendId : row.athleteId;
    const state = row.state === "yes" ? ("together" as const) : ("asked" as const);
    return [{ id: row.id, session_id: sessionId, friend_id: other, display_name: names.get(other) ?? "", state }];
  });
  return { asks: await asksOf(deps, caller, live), links };
}

/** Removes the link from both runs; either runner can. A run added by a yes stays in the log. */
export async function removeRanWith(deps: Deps, caller: Caller, id: RanWithID): Promise<null> {
  await deps.db
    .delete(ranWith)
    .where(
      and(eq(ranWith.id, id), or(eq(ranWith.athleteId, caller.athleteId), eq(ranWith.friendId, caller.athleteId))),
    );
  return null;
}
