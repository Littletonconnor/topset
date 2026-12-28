// What the app keeps for a lifter so signing out loses nothing: values only
// the app reads, and their profile photo and run routes. Row-level security with no
// policies keeps both out of Supabase's data API.
import { foreignKey, index, integer, primaryKey, text } from "drizzle-orm/pg-core";
import { athletes } from "./athletes.ts";
import { bytes, rowColumns } from "./columns.ts";
import { topset } from "./namespace.ts";

export const keptItems = topset
  .table(
    "kept_items",
    {
      ...rowColumns(),
      key: text("key").notNull(),
      /** Null once the lifter took it away. */
      value: text("value"),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.key] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
      index().on(table.athleteId, table.updatedAt),
    ],
  )
  .enableRLS();

export const keptFiles = topset
  .table(
    "kept_files",
    {
      ...rowColumns(),
      key: text("key").notNull(),
      /** Made from the bytes, so a phone knows whether its copy is current. */
      version: text("version").notNull(),
      /** How many bytes, so a lifter's space is added up without reading them. */
      size: integer("size").notNull(),
      /** Null once deleted: the row stays to tell the lifter's other phones. */
      bytes: bytes("bytes"),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.key] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
      index().on(table.athleteId, table.updatedAt),
    ],
  )
  .enableRLS();
