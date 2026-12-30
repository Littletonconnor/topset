// What the server does before it listens, so the first requests after a deploy
// don't wait for it: opening every database connection.
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { sql } from "drizzle-orm";
import { parseEnv } from "../src/config/env.ts";
import type { Fields, Level, Logger } from "../src/log.ts";
import { createServer } from "../src/server.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";

const POOL = 3;
/** Nothing listens on port 1, so connecting is refused at once. */
const NO_DATABASE = "postgres://topset:topset@127.0.0.1:1/topset";

const envFor = (url: string) =>
  parseEnv({ NODE_ENV: "test", AUTH_MODE: "dev", DATABASE_URL: url, DATABASE_POOL_MAX: String(POOL) });

function recorder() {
  const lines: { readonly level: Level; readonly msg: string; readonly fields: Fields }[] = [];
  const logger: Logger = {
    log: (level, msg, fields = {}) => {
      lines.push({ level, msg, fields });
    },
  };
  return { lines, logger };
}

let database: TestDatabase;

beforeAll(async () => {
  database = await createTestDatabase();
});

afterAll(async () => {
  await database.drop();
});

/** Connections open to the test database, leaving out the one that asks. */
async function openTo(url: string): Promise<number> {
  const name = new URL(url).pathname.slice(1);
  const [row] = await database.deps.db.execute<{ open: number }>(
    sql`select count(*)::int as open from pg_stat_activity where datname = ${name} and pid <> pg_backend_pid()`,
  );
  return row?.open ?? 0;
}

describe("warming up", () => {
  it("opens every connection in the pool", async () => {
    const { lines, logger } = recorder();
    const before = await openTo(database.url);
    const server = createServer(envFor(database.url), logger);
    await server.warmUp();
    expect((await openTo(database.url)) - before).toBe(POOL);
    expect(lines.map(({ level, msg }) => [level, msg])).toEqual([["info", "warmed up"]]);
    await server.close();
  });

  it("opens a closed connection again before anyone asks for it", async () => {
    const server = createServer(envFor(database.url), recorder().logger);
    await server.warmUp();
    const name = new URL(database.url).pathname.slice(1);
    const pool = await openTo(database.url);
    await server.deps.db.execute(
      sql`select pg_terminate_backend(pid) from pg_stat_activity where datname = ${name} and pid <> pg_backend_pid() and query = 'select 1' limit 1`,
    );
    const stop = server.stayWarm({ everyMs: 20 });
    await expect.poll(async () => openTo(database.url)).toBe(pool);
    stop();
    await server.close();
  });

  it("lets the server start, and says so, when the database can't be reached", async () => {
    const { lines, logger } = recorder();
    const server = createServer(envFor(NO_DATABASE), logger);
    await expect(server.warmUp()).resolves.toBeUndefined();
    expect(lines.map(({ level, msg }) => [level, msg])).toEqual([
      ["error", "connections not opened"],
      ["info", "warmed up"],
    ]);
  });
});
