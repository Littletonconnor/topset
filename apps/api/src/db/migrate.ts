// Runs every migration in db/migrations/ that the database has not seen. Used
// by `pnpm db:reset`, the test databases, and Railway's pre-deploy command.
import { fileURLToPath } from "node:url";
import { drizzle } from "drizzle-orm/postgres-js";
import { migrate } from "drizzle-orm/postgres-js/migrator";
import postgres from "postgres";
import { encryption } from "./encryption.ts";

export const MIGRATIONS = fileURLToPath(new URL("../../db/migrations", import.meta.url));

export async function migrateDatabase(url: string): Promise<void> {
  const client = postgres(url, { max: 1, onnotice: () => undefined, ...encryption(url) });
  try {
    await migrate(drizzle({ client }), { migrationsFolder: MIGRATIONS });
  } finally {
    await client.end({ timeout: 5 });
  }
}
