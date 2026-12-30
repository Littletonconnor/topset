// The reads the server runs on every database connection before it listens, so
// the first app to open after a deploy finds each of them already run once.
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { sql } from "drizzle-orm";
import { openDatabase } from "../src/db/client.ts";
import { rehearseReads } from "../src/services/rehearsal.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { threeFriends } from "./playedGame.ts";

const POOL = 3;

let friends: TestDatabase;
let nobody: TestDatabase;

beforeAll(async () => {
  [friends, nobody] = await Promise.all([createTestDatabase(), createTestDatabase()]);
  await threeFriends(friends);
});

afterAll(async () => {
  await Promise.all([friends.drop(), nobody.drop()]);
});

/** How many reads of Topset's tables each connection in the pool has planned. */
async function plannedOn(db: ReturnType<typeof openDatabase>["db"]): Promise<Map<number, number>> {
  // Each holds its connection while the others ask, so every connection answers once.
  const rows = await Promise.all(
    Array.from({ length: POOL }, async () =>
      db.transaction(async (tx) =>
        tx.execute<{ pid: number; reads: number }>(
          sql`select pg_backend_pid() as pid, count(*)::int as reads, pg_sleep(0.1)::text from pg_prepared_statements where statement ilike 'select%from "topset"%'`,
        ),
      ),
    ),
  );
  return new Map(rows.flat().map(({ pid, reads }) => [pid, reads]));
}

describe("rehearsing an open app's reads", () => {
  it("runs them on every connection", async () => {
    const { db, close } = openDatabase({ url: friends.url, poolMax: POOL });
    await rehearseReads({ ...friends.deps, db }, POOL);
    const planned = await plannedOn(db);
    expect(planned.size).toBe(POOL);
    for (const reads of planned.values()) {
      expect(reads).toBeGreaterThan(20);
    }
    await close();
  });

  it("has nothing to read before the first lifter joins", async () => {
    await expect(rehearseReads(nobody.deps, POOL)).resolves.toBeUndefined();
  });

  it("gives up when a table is locked, rather than hold the server up", async () => {
    await friends.deps.db.transaction(async (tx) => {
      await tx.execute(sql`lock table topset.goals in access exclusive mode`);
      await expect(rehearseReads(friends.deps, 1)).rejects.toThrow(/goals/u);
    });
  });
});
