// Reads what an app reads when it opens, on every database connection, before
// the first lifter asks. A connection's first run of a query is up to ten times
// slower than its next: Postgres loads what it knows of each table and plans the
// statement, once for each connection. Opening the connections is not enough:
// the first app to open after a deploy waited over a second for its answer.
import { sql } from "drizzle-orm";
import { friendships } from "../db/friends.ts";
import { sessions } from "../db/sessions.ts";
import { monthsWon } from "./automaticTrophies.ts";
import { userCaller } from "./caller.ts";
import type { Caller, Deps } from "./caller.ts";
import { withOwnExercises } from "./catalog.ts";
import { listConnections } from "./connectionPreferences.ts";
import { listCustomExercises } from "./customExercises.ts";
import { featureList } from "./features.ts";
import { loadChallengeWorld } from "./friendChallengeLoad.ts";
import { friendsTab } from "./friendReads.ts";
import { listGoals } from "./homeLayout.ts";
import { homeInsights } from "./insightRows.ts";
import { listPrograms } from "./programList.ts";
import { savedReports } from "./savedReports.ts";
import { sessionChanges } from "./sessionChanges.ts";

/** A lifter whose reads reach the most tables: one with a friend, else one with a workout, else nobody. */
async function anyLifter(deps: Deps): Promise<Caller | null> {
  const [friend] = await deps.db.select({ id: friendships.athleteId }).from(friendships).limit(1);
  const [lifter] =
    friend === undefined ? await deps.db.select({ id: sessions.athleteId }).from(sessions).limit(1) : [friend];
  return lifter === undefined ? null : userCaller(lifter.id);
}

/**
 * Everything read here is thrown away. Only services that never write: listing
 * proposals can end one and listing challenges can store a result, so those stay out.
 */
async function openApp(deps: Deps, caller: Caller): Promise<void> {
  const own = await listCustomExercises(deps, caller);
  await withOwnExercises(own, async () =>
    Promise.all([
      listConnections(deps, caller),
      savedReports(deps, caller, null),
      listGoals(deps, caller),
      homeInsights(deps, caller),
      friendsTab(deps, caller),
      loadChallengeWorld(deps, caller),
      monthsWon(deps, caller, []),
      featureList(deps, caller),
      listPrograms(deps, caller),
      sessionChanges(deps, caller, undefined),
    ]),
  );
}

/**
 * Runs the reads on `count` connections at once: a transaction holds a
 * connection to itself, so each gets its own. The transactions are read only,
 * and give up on a query that takes too long rather than hold up the server.
 * Throws what stopped one.
 */
export async function rehearseReads(deps: Deps, count: number): Promise<void> {
  const caller = await anyLifter(deps);
  if (caller === null) {
    return;
  }
  const rehearse = async () =>
    deps.db.transaction(
      async (tx) => {
        await tx.execute(sql`set local statement_timeout = '3s'`);
        await openApp({ ...deps, db: tx }, caller);
      },
      { accessMode: "read only" },
    );
  await Promise.all(Array.from({ length: count }, rehearse));
}
