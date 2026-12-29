// Supabase's data API must return nothing. It
// queries as the roles `anon` and `authenticated`. Here those roles are made
// locally and given every grant, as if the `topset` schema had been exposed by
// mistake; row-level security with no policies must still hide every row.
import postgres from "postgres";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { TABLES } from "../scripts/probeTables.ts";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";

const ROLES = ["anon", "authenticated"] as const;
let database: TestDatabase;
let sql: postgres.Sql;

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, { id: seededAthleteId(1), name: "Sam" });
  sql = postgres(database.url, { max: 1, onnotice: () => undefined });
  // Roles are shared by the whole server, so another run may have made them already.
  const setup = ROLES.map(
    (
      role,
    ) => `do $$ begin create role ${role} nologin; exception when duplicate_object or unique_violation then null; end $$;
      grant usage on schema topset to ${role};
      grant select, insert, update, delete on all tables in schema topset to ${role};`,
  );
  await sql.unsafe(setup.join("\n"));
});

afterAll(async () => {
  await sql.end({ timeout: 5 });
  await database.drop();
});

async function tables(): Promise<string[]> {
  const rows = await sql<
    { name: string }[]
  >`select tablename as name from pg_tables where schemaname = 'topset' order by 1`;
  return rows.map((row) => row.name);
}

describe("the topset schema", () => {
  it("has row-level security on every table and no policies", async () => {
    const rows = await sql<{ name: string; rls: boolean }[]>`
      select relname as name, relrowsecurity as rls from pg_class
      where relnamespace = 'topset'::regnamespace and relkind = 'r' order by 1`;
    expect(rows.filter((row) => !row.rls)).toEqual([]);
    expect(rows).toHaveLength(50);
    expect(await sql`select policyname from pg_policies where schemaname = 'topset'`).toHaveLength(0);
  });

  it("is tried whole by the production probe, from outside", async () => {
    expect([...TABLES]).toEqual(await tables());
  });

  it.each(ROLES)("returns no rows to %s, even with every grant", async (role) => {
    const names = await tables();
    const counts = await sql.begin(async (tx) => {
      await tx.unsafe(`set local role ${role}`);
      return Promise.all(
        names.map(
          async (name) => (await tx.unsafe<{ n: number }[]>(`select count(*)::int as n from topset.${name}`))[0]?.n,
        ),
      );
    });
    expect(counts).toEqual(names.map(() => 0));
  });

  it.each(ROLES)("changes nothing and inserts nothing for %s", async (role) => {
    const updated = await sql.begin(async (tx) => {
      await tx.unsafe(`set local role ${role}`);
      return (await tx.unsafe(`update topset.athletes set display_name = 'x'`)).count;
    });
    expect(updated).toBe(0);
    const insert = sql.begin(async (tx) => {
      await tx.unsafe(`set local role ${role}`);
      await tx.unsafe(`insert into topset.notes (id, athlete_id, created_by, updated_by, target_type, target_id, kind, body)
        values ('not_x', '${seededAthleteId(1)}', '{}', '{}', 'athlete', 'x', 'note', 'x')`);
    });
    // 42501: insufficient_privilege, which is what a row-level security refusal raises.
    await expect(insert).rejects.toMatchObject({ code: "42501" });
  });
});
