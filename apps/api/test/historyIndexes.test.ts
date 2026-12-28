// A lifter's training history comes from three indexes alone. Drizzle can't
// write them down, so this is what notices one dropped, or a column read that
// isn't in it: then every workout costs a page of the table again.
import { AthleteID, ExerciseID } from "@topset/schema/ids.ts";
import { sql } from "drizzle-orm";
import { afterAll, beforeAll, expect, test } from "vitest";
import { historyQuery } from "../src/services/historyQuery.ts";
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

/** The columns an index holds, those it is ordered by first. */
async function columnsIn(index: string): Promise<string[]> {
  const rows = await database.deps.db.execute<{ name: string }>(sql`
    select attname as name from pg_attribute where attrelid = to_regclass(${`topset.${index}`}) order by attnum`);
  return rows.map((row) => row.name);
}

test.each([
  ["sessions", ["athlete_id", "local_date"]],
  ["session_exercises", ["athlete_id", "session_id"]],
  ["sets", ["athlete_id", "session_exercise_id"]],
])("every column training history reads from %s is in its history index", async (table, orderedBy) => {
  const { sql: text } = historyQuery(database.deps.db, {
    lifterIds: [newId("ath", AthleteID)],
    exerciseIds: [ExerciseID.parse("push-up")],
    from: "2026-06-28",
    to: "2026-12-28",
  }).toSQL();
  const named = new RegExp(`"${table}"\\."(\\w+)"`, "g");
  const read = [...text.matchAll(named)].map(([, column]) => column);
  const held = await columnsIn(`${table}_history`);
  expect(held.slice(0, 2)).toEqual(orderedBy);
  expect(read.length).toBeGreaterThan(4);
  expect(held).toEqual(expect.arrayContaining(read));
});
