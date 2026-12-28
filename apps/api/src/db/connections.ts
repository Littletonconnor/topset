// AI connections: one per AI client the lifter connected, with the scopes they
// granted. Revoking keeps the row, so its history stays attributed.
import { boolean, doublePrecision, foreignKey, jsonb, primaryKey, text, unique } from "drizzle-orm/pg-core";
import type { Scope } from "@topset/schema/audit.ts";
import type { ConnectionID } from "@topset/schema/ids.ts";
import { athletes } from "./athletes.ts";
import { instant, rowColumns } from "./columns.ts";
import { topset } from "./namespace.ts";

export const aiConnections = topset
  .table(
    "ai_connections",
    {
      id: text("id").$type<ConnectionID>().notNull(),
      ...rowColumns(),
      client: text("client", { enum: ["claude", "chatgpt", "gemini", "cursor", "other"] }).notNull(),
      displayName: text("display_name").notNull(),
      oauthClientId: text("oauth_client_id").notNull(),
      scopes: jsonb("scopes").$type<Scope[]>().notNull(),
      autoAccept: text("auto_accept", { enum: ["off", "session_adjustments"] })
        .notNull()
        .default("off"),
      /** "Save check-ins in Topset": off shows reports in the chat only. */
      saveReports: boolean("save_reports").notNull().default(true),
      /** "Share health data": off hides readiness, sleep and HRV even when health:read was granted. */
      sharesHealth: boolean("shares_health").notNull().default(true),
      /** "Post findings to Home": whether this AI holds home:write. Chosen on the consent page, changed in the app. */
      postsToHome: boolean("posts_to_home").notNull().default(true),
      lastUsedAt: instant("last_used_at"),
      /** The read limit's token bucket: reads left when it was last topped up, and when. null: never read, so full. */
      readTokens: doublePrecision("read_tokens").notNull().default(0),
      readsRefilledAt: instant("reads_refilled_at"),
      /** When this connection last read Home, before AIs stopped posting findings there. Nothing writes it now. */
      homeCheckedAt: instant("home_checked_at"),
      revokedAt: instant("revoked_at"),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.id] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
      unique().on(table.athleteId, table.oauthClientId),
    ],
  )
  .enableRLS();
