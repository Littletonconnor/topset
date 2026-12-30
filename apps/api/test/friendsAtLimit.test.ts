// The Friends tab for a lifter with the most friends Topset allows, each with
// three weeks of training: it stays within the read budget the sweep holds
// every read to.
import { readFileSync } from "node:fs";
import { sql } from "drizzle-orm";
import { FRIENDS_MAX } from "@topset/schema/friends.ts";
import { AthleteID } from "@topset/schema/ids.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { userCaller } from "../src/services/caller.ts";
import { acceptFriendInvite, getFriendLink } from "../src/services/friendLinks.ts";
import { friendsTab } from "../src/services/friendReads.ts";
import { newId } from "../src/services/ids.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";

const budgets = JSON.parse(readFileSync(new URL("../../../perf-budgets.json", import.meta.url), "utf8")) as {
  budgets: { id: string; limit: number }[];
};
const READ_MS = budgets.budgets.find((budget) => budget.id === "mcp_read")?.limit ?? 0;

let database: TestDatabase;
const reader = userCaller(newId("ath", AthleteID));

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, { id: reader.athleteId, name: "Ana" });
  const friends = Array.from({ length: FRIENDS_MAX }, () => newId("ath", AthleteID));
  // One at a time: seeds share catalog rows, so parallel seeding races.
  await friends.reduce<Promise<void>>(async (previous, id, index) => {
    await previous;
    await seedWeek3(database.deps, { id, name: `Friend ${index}` });
    const { code } = await getFriendLink(database.deps, userCaller(id));
    await acceptFriendInvite(database.deps, reader, code);
  }, Promise.resolve());
  // A live database's autovacuum analyzes after bulk writes. Without it the
  // planner still thinks the tables are empty and picks plans no user would get.
  await database.deps.db.execute(sql`analyze`);
}, 300_000);

afterAll(async () => {
  await database.drop();
});

describe("the Friends tab at the friend limit", () => {
  it(`answers within the ${READ_MS} ms read budget`, async () => {
    expect(READ_MS).toBeGreaterThan(0);
    // One after another, so the calls don't compete; the first warms the pool.
    const runs = await [0, 1, 2, 3, 4, 5].reduce<Promise<number[]>>(async (previous) => {
      const done = await previous;
      const started = performance.now();
      const tab = await friendsTab(database.deps, reader);
      expect(tab.people).toHaveLength(FRIENDS_MAX + 1);
      return [...done, performance.now() - started];
    }, Promise.resolve([]));
    // The fastest: other work on the machine only ever adds to a run, and a slower read slows every one.
    expect(Math.min(...runs.slice(1))).toBeLessThan(READ_MS);
  });
});
