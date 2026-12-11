// Whether the database answers, for GET /healthz (RFC 0011, part 2).
import { sql } from "drizzle-orm";
import type { Deps } from "./caller.ts";

export async function databaseIsUp(deps: Deps): Promise<boolean> {
  try {
    await deps.db.execute(sql`select 1`);
    return true;
  } catch {
    return false;
  }
}
