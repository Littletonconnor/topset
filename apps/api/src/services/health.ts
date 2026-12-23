// Whether the database answers, for GET /healthz (RFC 0010, part 6).
import { sql } from "drizzle-orm";
import type { Deps } from "./caller.ts";

/** Asks the database for nothing. Throws what stopped it from answering. */
export async function pingDatabase(deps: Deps): Promise<void> {
  await deps.db.execute(sql`select 1`);
}
