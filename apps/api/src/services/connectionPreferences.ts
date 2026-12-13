// What the lifter sees and sets about their AI connections in the app: the
// list behind Settings › AI connections, the switches on each, and Disconnect.
import { and, asc, eq, isNull, sql } from "drizzle-orm";
import type { AiConnection } from "@topset/schema/audit.ts";
import type { ConnectionPreferences } from "@topset/schema/connectionPreferences.ts";
import type { ConnectionID } from "@topset/schema/ids.ts";
import { aiConnections } from "../db/connections.ts";
import type { Caller, Deps } from "./caller.ts";
import { scopesOf } from "./connections.ts";
import { instantOrNull, metaOf } from "./rows.ts";

type Row = typeof aiConnections.$inferSelect;

function toConnection(row: Row): AiConnection {
  return {
    id: row.id,
    ...metaOf(row),
    client: row.client,
    display_name: row.displayName,
    oauth_client_id: row.oauthClientId,
    scopes: scopesOf({ ...row, sharesHealth: true }),
    auto_accept: row.autoAccept,
    save_reports: row.saveReports,
    shares_health: row.sharesHealth,
    posts_to_home: row.postsToHome,
    last_used_at: instantOrNull(row.lastUsedAt),
    revoked_at: instantOrNull(row.revokedAt),
  };
}

const live = (caller: Caller) => and(eq(aiConnections.athleteId, caller.athleteId), isNull(aiConnections.revokedAt));

/** The caller's connections that still work, oldest first. */
export async function listConnections(deps: Deps, caller: Caller): Promise<AiConnection[]> {
  const rows = await deps.db
    .select()
    .from(aiConnections)
    .where(live(caller))
    .orderBy(asc(aiConnections.createdAt), asc(aiConnections.id));
  return rows.map(toConnection);
}

/** Sets one connection's switches. Returns null when the caller has no such connection, or it was disconnected. */
export async function setConnectionPreferences(
  deps: Deps,
  caller: Caller,
  input: { readonly id: ConnectionID; readonly preferences: ConnectionPreferences },
): Promise<AiConnection | null> {
  const { id, preferences } = input;
  const now = deps.now();
  const [row] = await deps.db
    .update(aiConnections)
    .set({
      autoAccept: preferences.auto_accept,
      saveReports: preferences.save_reports,
      sharesHealth: preferences.shares_health,
      postsToHome: preferences.posts_to_home,
      updatedAt: now,
      updatedBy: caller.actor,
      rev: sql`${aiConnections.rev} + 1`,
    })
    .where(and(live(caller), eq(aiConnections.id, id)))
    .returning();
  return row === undefined ? null : toConnection(row);
}

/**
 * Disconnects an AI. Its calls are refused from now on, since every call loads
 * its connection without revoked_at; the row stays so its history keeps its name.
 * Returns false when there was nothing left to revoke.
 */
export async function revokeConnection(deps: Deps, caller: Caller, id: ConnectionID): Promise<boolean> {
  const now = deps.now();
  const revoked = await deps.db
    .update(aiConnections)
    .set({ revokedAt: now, updatedAt: now, updatedBy: caller.actor, rev: sql`${aiConnections.rev} + 1` })
    .where(and(live(caller), eq(aiConnections.id, id)))
    .returning({ id: aiConnections.id });
  return revoked.length > 0;
}
