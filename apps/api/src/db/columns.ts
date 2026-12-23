// The columns every user row carries (rowMeta in @topset/schema): its owner,
// who made and last changed it, a revision for sync, and a soft delete.
import { customType, integer, jsonb, text, timestamp } from "drizzle-orm/pg-core";
import type { Actor } from "@topset/schema/attribution.ts";
import type { AthleteID } from "@topset/schema/ids.ts";

export const instant = (name: string) => timestamp(name, { withTimezone: true, precision: 3, mode: "date" });

/** Raw bytes. Drizzle has no column for them. */
export const bytes = customType<{ data: Buffer }>({ dataType: () => "bytea" });

/** Owner and audit columns. Every table's primary key starts with athlete_id. */
export function rowColumns() {
  return {
    athleteId: text("athlete_id").$type<AthleteID>().notNull(),
    createdAt: instant("created_at").notNull().defaultNow(),
    createdBy: jsonb("created_by").$type<Actor>().notNull(),
    updatedAt: instant("updated_at").notNull().defaultNow(),
    updatedBy: jsonb("updated_by").$type<Actor>().notNull(),
    rev: integer("rev").notNull().default(0),
    deletedAt: instant("deleted_at"),
  };
}
