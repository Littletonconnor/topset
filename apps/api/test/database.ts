// A fresh, migrated database per test file, so files run in parallel and never
// touch development data. Needs local Postgres: `pnpm db:reset` starts it.
import { randomBytes } from "node:crypto";
import postgres from "postgres";
import { openDatabase } from "../src/db/client.ts";
import { migrateDatabase } from "../src/db/migrate.ts";
import type { Deps } from "../src/services/caller.ts";

/** The server to make test databases on; a superuser so tests can also create Supabase's roles. */
export const ADMIN_URL = process.env.TEST_DATABASE_ADMIN_URL ?? "postgres://topset:topset@localhost:5432/postgres";

export interface TestDatabase {
  readonly url: string;
  readonly deps: Deps;
  readonly drop: () => Promise<void>;
}

function urlFor(name: string): string {
  const url = new URL(ADMIN_URL);
  url.pathname = `/${name}`;
  return url.toString();
}

async function admin<T>(run: (sql: postgres.Sql) => Promise<T>): Promise<T> {
  const sql = postgres(ADMIN_URL, { max: 1, onnotice: () => undefined, connect_timeout: 5 });
  try {
    return await run(sql);
  } catch (error) {
    const hint = `Postgres is not reachable at ${new URL(ADMIN_URL).host}. Run \`pnpm db:reset\` (needs Docker).`;
    throw new Error(hint, { cause: error });
  } finally {
    await sql.end({ timeout: 5 });
  }
}

/** Tuesday 15 Dec 2026, 2 pm in Chicago: "today" in the week3 seed. */
export const SEED_NOW = new Date("2026-12-15T20:00:00Z");

export async function createTestDatabase(options: { now?: Date } = {}): Promise<TestDatabase> {
  const name = `topset_test_${randomBytes(6).toString("hex")}`;
  await admin(async (sql) => sql`create database ${sql(name)}`);
  const url = urlFor(name);
  await migrateDatabase(url);
  const database = openDatabase({ url, poolMax: 4 });
  return {
    url,
    deps: { db: database.db, now: () => options.now ?? SEED_NOW },
    drop: async () => {
      await database.close();
      await admin(async (sql) => sql`drop database if exists ${sql(name)} with (force)`);
    },
  };
}
