// The change log. Append-only: every write adds one event, and undo adds
// another that points at the one it undid.
import { boolean, foreignKey, index, jsonb, primaryKey, text } from "drizzle-orm/pg-core";
import type { Actor } from "@topset/schema/attribution.ts";
import type { ChangeAction } from "@topset/schema/audit.ts";
import type { ChangeID, ConnectionID } from "@topset/schema/ids.ts";
import { athletes } from "./athletes.ts";
import { instant, rowColumns } from "./columns.ts";
import { topset } from "./namespace.ts";

export const changeEvents = topset
  .table(
    "change_events",
    {
      id: text("id").$type<ChangeID>().notNull(),
      ...rowColumns(),
      at: instant("at").notNull(),
      actor: jsonb("actor").$type<Actor>().notNull(),
      /** The actor's connection, as a column so "this connection's changes" is an index scan. */
      connectionId: text("connection_id").$type<ConnectionID>(),
      action: text("action").$type<ChangeAction>().notNull(),
      entityType: text("entity_type").notNull(),
      entityId: text("entity_id").notNull(),
      summary: text("summary").notNull(),
      reason: text("reason"),
      before: jsonb("before"),
      after: jsonb("after"),
      undoable: boolean("undoable").notNull(),
      revertOf: text("revert_of").$type<ChangeID>(),
      revertedBy: text("reverted_by").$type<ChangeID>(),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.id] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
      index().on(table.athleteId, table.at),
      index().on(table.athleteId, table.entityType, table.entityId),
    ],
  )
  .enableRLS();
