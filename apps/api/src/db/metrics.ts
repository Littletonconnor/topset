// Raw body metrics from wearables or manual entry, and the sources they come
// from. Readiness is derived from them.
import { date, doublePrecision, foreignKey, index, primaryKey, text, unique } from "drizzle-orm/pg-core";
import { athletes } from "./athletes.ts";
import { instant, rowColumns } from "./columns.ts";
import { topset } from "./namespace.ts";
import type { DataSourceID, MetricID } from "@topset/schema/ids.ts";

/** A wearable link: one row per athlete and provider. */
export const dataSources = topset
  .table(
    "data_sources",
    {
      id: text("id").$type<DataSourceID>().notNull(),
      ...rowColumns(),
      provider: text("provider", { enum: ["apple_health", "whoop", "oura", "garmin", "manual"] }).notNull(),
      status: text("status", { enum: ["connected", "needs_reauth", "revoked"] }).notNull(),
      lastSyncAt: instant("last_sync_at"),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.id] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
      unique().on(table.athleteId, table.provider),
    ],
  )
  .enableRLS();

export const metrics = topset
  .table(
    "metrics",
    {
      id: text("id").$type<MetricID>().notNull(),
      ...rowColumns(),
      type: text("type", {
        enum: ["hrv_ms", "resting_hr_bpm", "sleep_min", "recovery_score", "bodyweight_lb", "steps", "active_kcal"],
      }).notNull(),
      value: doublePrecision("value").notNull(),
      measuredAt: instant("measured_at").notNull(),
      localDate: date("local_date", { mode: "string" }).notNull(),
      sourceId: text("source_id").$type<DataSourceID>().notNull(),
      externalId: text("external_id"),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.id] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
      unique().on(table.athleteId, table.sourceId, table.externalId),
      index().on(table.athleteId, table.type, table.localDate),
    ],
  )
  .enableRLS();
