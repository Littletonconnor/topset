// The lifter's AI connections. An MCP call always runs as one: its scopes
// decide which tools it sees, and its id is what proposals, idempotency keys
// and the change log are kept against.
import { and, eq, isNull } from "drizzle-orm";
import type { Scope } from "@topset/schema/audit.ts";
import { ConnectionID } from "@topset/schema/ids.ts";
import { aiConnections } from "../db/connections.ts";
import { ALL_SCOPES, aiCaller } from "./caller.ts";
import type { Caller, Connection, Deps } from "./caller.ts";

type ConnectionRow = typeof aiConnections.$inferSelect;

/**
 * What the connection may do now. Health sharing off withholds health:read
 * without forgetting it was granted. Posting to Home is the lifter's switch:
 * on grants home:write, off withholds it, whatever the consent page said.
 */
export function scopesOf(row: Pick<ConnectionRow, "scopes" | "sharesHealth" | "postsToHome">): Scope[] {
  const kept = row.scopes.filter((scope) => scope !== "home:write" && (row.sharesHealth || scope !== "health:read"));
  return row.postsToHome ? [...kept, "home:write"] : kept;
}

export function connectionOf(row: ConnectionRow): Connection {
  return {
    connectionId: row.id,
    name: row.displayName,
    client: row.client,
    scopes: scopesOf(row),
    autoAccept: row.autoAccept,
    saveReports: row.saveReports,
  };
}

/** The connection's id for the dev token: the athlete's own ULID under the con_ prefix, so it is stable. */
export function devConnectionId(caller: Caller): ConnectionID {
  return ConnectionID.parse(`con_${caller.athleteId.slice("ath_".length)}`);
}

/**
 * In dev sign-in, an MCP call comes from the lifter's own token. It runs as a
 * "Dev" connection with every scope, made on first use, so every tool can be
 * tried locally and writes are attributed like any AI's.
 */
export async function devConnection(deps: Deps, caller: Caller): Promise<Caller | null> {
  if (caller.connection !== null) {
    return caller;
  }
  const id = devConnectionId(caller);
  await deps.db
    .insert(aiConnections)
    .values({
      id,
      athleteId: caller.athleteId,
      createdBy: caller.actor,
      updatedBy: caller.actor,
      client: "other",
      displayName: "Dev",
      oauthClientId: "dev",
      scopes: [...ALL_SCOPES],
    })
    .onConflictDoNothing();
  return connectionCaller(deps, caller, id);
}

/** The caller acting through one of their connections, or null when it is revoked or not theirs. */
export async function connectionCaller(deps: Deps, caller: Caller, id: ConnectionID): Promise<Caller | null> {
  const [row] = await deps.db
    .select()
    .from(aiConnections)
    .where(
      and(eq(aiConnections.athleteId, caller.athleteId), eq(aiConnections.id, id), isNull(aiConnections.revokedAt)),
    );
  if (row === undefined) {
    return null;
  }
  return aiCaller(caller.athleteId, connectionOf(row));
}

/** Display names of the caller's connections, for attributing old rows. */
export async function connectionNames(deps: Deps, caller: Caller): Promise<Map<ConnectionID, string>> {
  const rows = await deps.db
    .select({ id: aiConnections.id, name: aiConnections.displayName })
    .from(aiConnections)
    .where(eq(aiConnections.athleteId, caller.athleteId));
  return new Map(rows.map((row) => [row.id, row.name]));
}
