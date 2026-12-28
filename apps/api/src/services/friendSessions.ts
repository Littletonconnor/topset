// Each lifter's last six months of workouts, kept in the server's memory for the
// friends' pages. The Friends tab, challenges, awards and leaderboard all read
// the same sets, every minute a phone is open, so they are read from the
// database once and again only when that lifter's workouts change. A stamp over
// the workouts' revisions, asked on every read, says whether they did: nothing
// here can go stale, and nothing has to be told that a workout was saved.
import { and, between, inArray, sql } from "drizzle-orm";
import type { AthleteID } from "@topset/schema/ids.ts";
import { sessions } from "../db/sessions.ts";
import type { Database } from "../db/client.ts";
import { addToEvent } from "../requestEvent.ts";
import type { Caller, Deps } from "./caller.ts";
import { loadFriendSessions } from "./history.ts";
import type { FriendSession } from "./history.ts";

/** Lifters kept at once, the longest unread dropped first: about 2 MB each. */
const KEPT_LIFTERS = 60;

/** The days read, both included. */
interface Window {
  readonly from: string;
  readonly to: string;
}

/** One lifter's workouts as of one stamp. Every request that reads them shares the one list, so nothing may change it. */
interface Kept {
  readonly stamp: string;
  readonly loading: Promise<readonly FriendSession[]>;
}

/** By database, so each test's own never meets another's; a transaction's reads are dropped with it. */
const keptBy = new WeakMap<Database, Map<AthleteID, Kept>>();

function keptIn(db: Database): Map<AthleteID, Kept> {
  const found = keptBy.get(db) ?? new Map<AthleteID, Kept>();
  keptBy.set(db, found);
  return found;
}

/** A value that differs whenever one of a lifter's workouts in the window was added, changed or deleted. */
async function stampsOf(deps: Deps, ids: readonly AthleteID[], window: Window): Promise<Map<AthleteID, string>> {
  const revision = sql`${sessions.id} || ':' || ${sessions.rev} || ':' || extract(epoch from ${sessions.updatedAt})`;
  const rows = await deps.db
    .select({
      id: sessions.athleteId,
      stamp: sql<string>`count(*) || ':' || bit_xor(hashtextextended(${revision}, 0))`,
    })
    .from(sessions)
    .where(and(inArray(sessions.athleteId, [...ids]), between(sessions.localDate, window.from, window.to)))
    .groupBy(sessions.athleteId);
  const stamps = new Map(rows.map((row) => [row.id, row.stamp]));
  return new Map(ids.map((id) => [id, `${window.from}:${window.to}:${stamps.get(id) ?? "none"}`]));
}

/** Reads the given lifters' workouts in one query and keeps each one's under its stamp. */
function load(
  deps: Deps,
  caller: Caller,
  read: {
    readonly ids: readonly AthleteID[];
    readonly stamps: ReadonlyMap<AthleteID, string>;
    readonly window: Window;
  },
): void {
  const kept = keptIn(deps.db);
  const reading = loadFriendSessions(deps, caller, {
    ...read.window,
    friendIds: read.ids.filter((id) => id !== caller.athleteId),
    own: read.ids.includes(caller.athleteId),
    exerciseIds: null,
  });
  for (const id of read.ids) {
    const loading = reading.then((byLifter) => byLifter.get(id) ?? []);
    const entry = { stamp: read.stamps.get(id) ?? "", loading };
    kept.set(id, entry);
    // A failed read is asked again next time; whoever waits for this one hears of the failure itself.
    loading.catch(() => {
      if (kept.get(id) === entry) {
        kept.delete(id);
      }
    });
  }
}

/** The caller's workouts and those of lifters already checked to be their friends, by lifter. */
export async function keptSessions(
  deps: Deps,
  caller: Caller,
  scope: Window & { readonly friendIds: readonly AthleteID[] },
): Promise<Map<AthleteID, readonly FriendSession[]>> {
  const { friendIds, from, to } = scope;
  const ids = [...new Set([caller.athleteId, ...friendIds])];
  // Before the workouts, never beside them: a workout saved in between then reads as changed next time.
  const stamps = await stampsOf(deps, ids, { from, to });
  const kept = keptIn(deps.db);
  const changed = ids.filter((id) => kept.get(id)?.stamp !== stamps.get(id));
  addToEvent({ lifters_read: changed.length });
  if (changed.length > 0) {
    load(deps, caller, { ids: changed, stamps, window: { from, to } });
  }
  const wanted = ids.flatMap((id) => {
    const entry = kept.get(id);
    if (entry === undefined) {
      return [];
    }
    // Moved to the end, so the first is always the one longest unread.
    kept.delete(id);
    kept.set(id, entry);
    return [{ id, loading: entry.loading }];
  });
  for (const id of [...kept.keys()].slice(0, Math.max(0, kept.size - KEPT_LIFTERS))) {
    kept.delete(id);
  }
  return new Map(await Promise.all(wanted.map(async ({ id, loading }) => [id, await loading] as const)));
}
