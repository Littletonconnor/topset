// Delete all data and Delete account: what each removes, what each keeps, and
// that another lifter's rows are never touched. Ana and Ben are seeded the same.
import { randomUUID } from "node:crypto";
import { getTableName, sql } from "drizzle-orm";
import { afterAll, beforeEach, describe, expect, it } from "vitest";
import { FeedbackID } from "@topset/schema/ids.ts";
import { feedback } from "../src/db/feedback.ts";
import { athleteIdForUser, userIdForAthlete } from "../src/services/auth.ts";
import { userCaller } from "../src/services/caller.ts";
import {
  ACCOUNT_TABLES,
  SignInNotRemoved,
  TRAINING_TABLES,
  deleteAccount,
  deleteTrainingData,
} from "../src/services/deleteAccount.ts";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { connectAi } from "./aiConnection.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";

const anaUser = randomUUID();
const ana = userCaller(athleteIdForUser(anaUser));
const ben = userCaller(seededAthleteId(2));
const databases: TestDatabase[] = [];
let database: TestDatabase;

/** Every table in the topset schema with an athlete_id, and how many rows each holds for one lifter. */
async function rowsOf(athleteId: string): Promise<Record<string, number>> {
  const tables = await database.deps.db.execute<{ table_name: string }>(
    sql`select table_name from information_schema.columns
        where table_schema = 'topset' and column_name = 'athlete_id' order by table_name`,
  );
  const counts = await Promise.all(
    tables.map(async ({ table_name: name }) => {
      const [row] = await database.deps.db.execute<{ count: number }>(
        sql`select count(*)::int as count from ${sql.identifier("topset")}.${sql.identifier(name)}
            where athlete_id = ${athleteId}`,
      );
      return [name, row?.count ?? 0] as const;
    }),
  );
  return Object.fromEntries(counts);
}

const nameOf = getTableName;

const refusing = (): Promise<void> => Promise.reject(new Error("Supabase's admin users endpoint answered 500"));

beforeEach(async () => {
  database = await createTestDatabase();
  databases.push(database);
  await seedWeek3(database.deps, { id: ana.athleteId, name: "Ana" });
  await seedWeek3(database.deps, { id: ben.athleteId, name: "Ben" });
  await connectAi(database.deps, ana.athleteId);
  await database.deps.db.insert(feedback).values({
    id: FeedbackID.parse("fbk_01JQ0000000000000000000001"),
    athleteId: ana.athleteId,
    createdBy: ana.actor,
    updatedBy: ana.actor,
    body: "The rest timer kept running.",
    appVersion: "1.0 (1)",
    device: "iPhone17,1 · iOS 26.2",
    screen: "settings",
    sentAt: database.deps.now(),
  });
});

afterAll(async () => {
  await Promise.all(databases.map(async (each) => each.drop()));
});

describe("the delete lists", () => {
  it("name every table that holds a lifter's rows, once", async () => {
    const listed = [...TRAINING_TABLES, ...ACCOUNT_TABLES].map(nameOf).toSorted();
    expect(listed).toEqual(Object.keys(await rowsOf(ana.athleteId)).toSorted());
  });
});

describe("userIdForAthlete", () => {
  it("gives back the Supabase user an athlete id was made from", () => {
    expect(userIdForAthlete(ana.athleteId)).toBe(anaUser);
  });
});

describe("delete all data", () => {
  it("empties the training tables and keeps the account", async () => {
    const benBefore = await rowsOf(ben.athleteId);
    await deleteTrainingData(database.deps, ana);
    const after = await rowsOf(ana.athleteId);
    for (const table of TRAINING_TABLES.map(nameOf)) {
      expect(after[table], table).toBe(0);
    }
    expect(after.athletes).toBe(1);
    expect(after.settings).toBe(1);
    expect(after.ai_connections).toBe(1);
    expect(after.feedback).toBe(1);
    expect(await rowsOf(ben.athleteId)).toEqual(benBefore);
  });

  it("can be sent again", async () => {
    await deleteTrainingData(database.deps, ana);
    await expect(deleteTrainingData(database.deps, ana)).resolves.toBeUndefined();
  });
});

describe("delete account", () => {
  it("leaves no row of the lifter's, removes their sign-in, and keeps every other lifter's", async () => {
    const benBefore = await rowsOf(ben.athleteId);
    const removed: string[] = [];
    await deleteAccount(database.deps, ana, (userId) => {
      removed.push(userId);
      return Promise.resolve();
    });
    expect(Object.values(await rowsOf(ana.athleteId)).every((count) => count === 0)).toBe(true);
    expect(removed).toEqual([anaUser]);
    expect(await rowsOf(ben.athleteId)).toEqual(benBefore);
  });

  it("deletes the rows even when Supabase refuses, and says the sign-in is left", async () => {
    await expect(deleteAccount(database.deps, ana, refusing)).rejects.toBeInstanceOf(SignInNotRemoved);
    expect(Object.values(await rowsOf(ana.athleteId)).every((count) => count === 0)).toBe(true);
  });
});
