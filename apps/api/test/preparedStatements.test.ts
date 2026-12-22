// Every query with a parameter is a named prepared statement, on the pool, in
// a transaction and in a savepoint: an unnamed one takes two trips to the
// database each time it runs instead of one.
import { AthleteID } from "@topset/schema/ids.ts";
import { eq, sql } from "drizzle-orm";
import { afterAll, beforeAll, expect, test } from "vitest";
import { athletes } from "../src/db/athletes.ts";
import type { Transaction } from "../src/db/client.ts";
import { openDatabase } from "../src/db/client.ts";
import { newId } from "../src/services/ids.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";

let database: TestDatabase;

beforeAll(async () => {
  database = await createTestDatabase();
});

afterAll(async () => {
  await database.drop();
});

type Runner = Pick<Transaction, "select" | "execute">;

/** How many statements naming `column` this connection keeps prepared. */
async function kept(db: Runner, column: string): Promise<number> {
  const rows = await db.execute<{ statement: string }>(sql`select statement from pg_prepared_statements`);
  return rows.filter((row) => row.statement.startsWith(`select "${column}"`)).length;
}

const id = newId("ath", AthleteID);

const byTz = async (on: Runner) => on.select({ tz: athletes.tz }).from(athletes).where(eq(athletes.id, id));
const byGoal = async (on: Runner) => on.select({ goal: athletes.goal }).from(athletes).where(eq(athletes.id, id));
const bySex = async (on: Runner) => on.select({ sex: athletes.sex }).from(athletes).where(eq(athletes.id, id));

test("a query is prepared once and reused on the pool, in a transaction and in a savepoint", async () => {
  const { db, close } = openDatabase({ url: database.url, poolMax: 1 });
  await byTz(db);
  await byTz(db);
  expect(await kept(db, "tz")).toBe(1);

  await db.transaction(async (tx) => {
    await byGoal(tx);
    expect(await kept(tx, "goal")).toBe(1);
    await tx.transaction(async (inner) => {
      await bySex(inner);
      expect(await kept(inner, "sex")).toBe(1);
    });
  });
  await close();
});
