// The migration that kept weights off for everyone who joined before friends
// saw them from the start.
import { readFile } from "node:fs/promises";
import { AthleteID } from "@topset/schema/ids.ts";
import { sql } from "drizzle-orm";
import { afterAll, beforeAll, expect, it } from "vitest";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { userCaller } from "../src/services/caller.ts";
import { getFriendSharing, putFriendSharing } from "../src/services/friendships.ts";
import { newId } from "../src/services/ids.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";

const MIGRATION = new URL("../db/migrations/0031_weights_asked_first.sql", import.meta.url);

let database: TestDatabase;

beforeAll(async () => {
  database = await createTestDatabase();
});

afterAll(async () => {
  await database.drop();
});

async function lifter(name: string) {
  const id = newId("ath", AthleteID);
  await seedWeek3(database.deps, { id, name });
  return userCaller(id);
}

it("keeps weights off for lifters already here, leaves what they chose, and shares them for a new one", async () => {
  const { deps } = database;
  const [untouched, chose] = [await lifter("Ana"), await lifter("Ben")];
  const choice = { days: false, workouts: true, strength: true, weights: true };
  await putFriendSharing(deps, chose, choice);
  await deps.db.execute(sql.raw(await readFile(MIGRATION, "utf8")));
  expect(await getFriendSharing(deps, untouched)).toEqual({
    days: true,
    workouts: true,
    strength: true,
    weights: false,
  });
  expect(await getFriendSharing(deps, chose)).toEqual(choice);
  expect(await getFriendSharing(deps, await lifter("Cam"))).toMatchObject({ weights: true });
});
