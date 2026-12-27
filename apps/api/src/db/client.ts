// The connection pool and the Drizzle handle. One small pool per process,
// with prepared statements on (preparedStatements.ts): the API connects through
// Supabase's session pooler, which keeps them (RFC 0010, parts 2 and 9).
import { drizzle } from "drizzle-orm/postgres-js";
import postgres from "postgres";
import { athletes } from "./athletes.ts";
import { changeEvents } from "./changes.ts";
import { aiConnections } from "./connections.ts";
import { encryption } from "./encryption.ts";
import { idempotencyKeys } from "./idempotency.ts";
import { dataSources, metrics } from "./metrics.ts";
import { notes } from "./notes.ts";
import { preparing } from "./preparedStatements.ts";
import { programs, programVersions } from "./programs.ts";
import { proposals } from "./proposals.ts";
import { sessionExercises, sessions, sets } from "./sessions.ts";
import { gyms, settings } from "./settings.ts";

export const tables = {
  athletes,
  settings,
  gyms,
  programs,
  programVersions,
  sessions,
  sessionExercises,
  sets,
  notes,
  metrics,
  dataSources,
  aiConnections,
  proposals,
  changeEvents,
  idempotencyKeys,
};

export interface DatabaseOptions {
  readonly url: string;
  readonly poolMax: number;
}

/** Supabase's transaction pooler, the one kind of connection that can't keep a statement between queries. */
const TRANSACTION_POOLER_PORT = "6543";

export function openDatabase(options: DatabaseOptions) {
  let closed = 0;
  const client = postgres(options.url, {
    max: options.poolMax,
    // postgres.js would close each one after 30 to 60 minutes, and the next request would wait for a new one.
    max_lifetime: null,
    onnotice: () => undefined,
    onclose: () => {
      closed += 1;
    },
    ...encryption(options.url),
  });
  const keepsStatements = new URL(options.url).port !== TRANSACTION_POOLER_PORT;
  const db = drizzle({ client: keepsStatements ? preparing(client) : client, schema: tables, casing: "snake_case" });
  return { db, close: async () => client.end({ timeout: 5 }), closedCount: () => closed };
}

/** What reads and writes go through: the pool, or a transaction, so a service can run inside one another opened. */
export type Database = Omit<ReturnType<typeof openDatabase>["db"], "$client">;

/** A transaction handle: what services write through when several rows change together. */
export type Transaction = Parameters<Parameters<Database["transaction"]>[0]>[0];
