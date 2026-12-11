// pnpm db:reset [--seed <scenario>]: start local Postgres if it is down, drop
// and recreate the development database, migrate it, and load a scenario. The
// seeded athlete signs in with the dev token printed at the end.
import { spawnSync } from "node:child_process";
import { parseArgs } from "node:util";
import postgres from "postgres";
import { openDatabase } from "../src/db/client.ts";
import { migrateDatabase } from "../src/db/migrate.ts";
import { devToken } from "../src/services/auth.ts";
import { seededAthleteId } from "./seeds/build.ts";
import { SCENARIOS } from "./seeds/scenarios.ts";

const DEFAULT_URL = "postgres://topset:topset@localhost:5432/topset_dev";
const url = new URL(process.env["DATABASE_URL"] ?? DEFAULT_URL);
const { values } = parseArgs({ options: { seed: { type: "string", default: "week3" } } });
const scenario = SCENARIOS[values.seed];

async function reachable(adminUrl: string): Promise<boolean> {
  const sql = postgres(adminUrl, { max: 1, connect_timeout: 2, onnotice: () => undefined });
  try {
    await sql`select 1`;
    return true;
  } catch {
    return false;
  } finally {
    await sql.end({ timeout: 2 });
  }
}

async function recreate(adminUrl: string, name: string): Promise<void> {
  const sql = postgres(adminUrl, { max: 1, onnotice: () => undefined });
  try {
    await sql`drop database if exists ${sql(name)} with (force)`;
    await sql`create database ${sql(name)}`;
  } finally {
    await sql.end({ timeout: 5 });
  }
}

async function main(): Promise<number> {
  if (scenario === undefined) {
    console.error(`Unknown scenario "${values.seed}". Scenarios: ${Object.keys(SCENARIOS).join(", ")}.`);
    return 2;
  }
  const admin = new URL(url);
  admin.pathname = "/postgres";
  if (!(await reachable(admin.toString()))) {
    console.log("db:reset: starting Postgres 17 in Docker (compose.yaml)");
    const up = spawnSync("docker", ["compose", "up", "--detach", "--wait"], { stdio: "inherit" });
    if (up.status !== 0) {
      console.error("db:reset: could not start Postgres. Is Docker running?");
      return 1;
    }
  }
  const name = url.pathname.slice(1);
  await recreate(admin.toString(), name);
  await migrateDatabase(url.toString());
  const database = openDatabase({ url: url.toString(), poolMax: 2 });
  const athlete = { id: seededAthleteId(1), name: "Sam" };
  await scenario({ db: database.db, now: () => new Date() }, athlete);
  await database.close();
  console.log(`db:reset: ${name} migrated and seeded with "${values.seed}".`);
  console.log(`db:reset: sign in as ${athlete.name} with  Authorization: Bearer ${devToken(athlete.id)}`);
  return 0;
}

process.exitCode = await main();
