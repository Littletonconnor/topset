// pnpm db:migrate: applies new migrations to DATABASE_URL. Railway runs it as
// the pre-deploy command, before the new version takes traffic.
// Errors name the problem but never print the URL, which holds the password.
import { migrateDatabase } from "../src/db/migrate.ts";

const url = process.env.DATABASE_URL;
if (url === undefined || !URL.canParse(url)) {
  const problem =
    url === undefined ? "is not set" : "is not a URL; it starts with postgresql://, with no name= before it";
  console.error(`db:migrate: DATABASE_URL ${problem}. See apps/api/.env.example.`);
  process.exitCode = 2;
} else {
  try {
    await migrateDatabase(url);
    console.log("db:migrate: up to date.");
  } catch (error) {
    console.error(`db:migrate: failed: ${error instanceof Error ? error.message : "unknown error"}`);
    process.exitCode = 1;
  }
}
