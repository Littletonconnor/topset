// Write results kept by idempotency key, so a retried write returns the first
// result and writes nothing. Keys are unique per connection. The rows also
// count writes for the per-connection rate limit.
import { foreignKey, index, jsonb, primaryKey, text } from "drizzle-orm/pg-core";
import type { AthleteID, ConnectionID } from "@topset/schema/ids.ts";
import { athletes } from "./athletes.ts";
import { instant } from "./columns.ts";
import { topset } from "./namespace.ts";

export const idempotencyKeys = topset
  .table(
    "idempotency_keys",
    {
      athleteId: text("athlete_id").$type<AthleteID>().notNull(),
      connectionId: text("connection_id").$type<ConnectionID>().notNull(),
      key: text("key").notNull(),
      tool: text("tool").notNull(),
      /** sha256 of the input, so a reused key with different input can be told apart. */
      inputHash: text("input_hash").notNull(),
      result: jsonb("result").notNull(),
      createdAt: instant("created_at").notNull().defaultNow(),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.connectionId, table.key] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
      index().on(table.athleteId, table.connectionId, table.createdAt),
    ],
  )
  .enableRLS();
