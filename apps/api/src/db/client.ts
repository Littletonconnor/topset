// The connection pool and the Drizzle handle. One small pool per process,
// with prepared statements on: the API connects through Supabase's session
// pooler, which keeps them (RFC 0010, part 2; RFC 0012, part 3).
import { drizzle } from "drizzle-orm/postgres-js";
import postgres from "postgres";
import { athletes } from "./athletes.ts";
import { metrics } from "./metrics.ts";
import { notes } from "./notes.ts";
import { programs, programVersions } from "./programs.ts";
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
};

export interface DatabaseOptions {
  readonly url: string;
  readonly poolMax: number;
}

export function openDatabase(options: DatabaseOptions) {
  const client = postgres(options.url, { max: options.poolMax, onnotice: () => undefined });
  const db = drizzle({ client, schema: tables, casing: "snake_case" });
  return { db, close: async () => client.end({ timeout: 5 }) };
}

export type Database = ReturnType<typeof openDatabase>["db"];
