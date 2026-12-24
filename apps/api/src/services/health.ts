// Whether the database answers, for GET /healthz (RFC 0010, part 6), and
// opening the connections to it before the first request needs them.
import { sql } from "drizzle-orm";
import type { Deps } from "./caller.ts";

/** Asks the database for nothing. Throws what stopped it from answering. */
export async function pingDatabase(deps: Deps): Promise<void> {
  await deps.db.execute(sql`select 1`);
}

/**
 * Opens `count` connections by asking for nothing on each at once: the pool
 * opens another for every query it has no free connection for. Throws what
 * stopped one from opening.
 */
export async function openConnections(deps: Deps, count: number): Promise<void> {
  await Promise.all(Array.from({ length: count }, async () => pingDatabase(deps)));
}
