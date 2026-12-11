// pnpm db:migrate: applies new migrations to DATABASE_URL. Railway runs it as
// the pre-deploy command, before the new version takes traffic (RFC 0011).
import { migrateDatabase } from "../src/db/migrate.ts";

const url = process.env["DATABASE_URL"];
if (url === undefined) {
  console.error("db:migrate: DATABASE_URL is not set. See apps/api/.env.example.");
  process.exitCode = 2;
} else {
  await migrateDatabase(url);
  console.log("db:migrate: up to date.");
}
