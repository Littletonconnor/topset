// The people Topset's developer names, with their groups, and what is turned
// on for whom. Rows belong to the developer who wrote them; the server reads
// them for every lifter to learn who that lifter is.
import { check, foreignKey, integer, primaryKey, text, uniqueIndex } from "drizzle-orm/pg-core";
import { sql } from "drizzle-orm";
import type { AthleteID, NamedPersonID } from "@topset/schema/ids.ts";
import { athletes } from "./athletes.ts";
import { rowColumns } from "./columns.ts";
import { topset } from "./namespace.ts";

export const namedPeople = topset
  .table(
    "named_people",
    {
      id: text("id").$type<NamedPersonID>().notNull(),
      ...rowColumns(),
      /** Lower case. Null for someone named by lifter id. */
      email: text("email"),
      /** Filled in the first time someone named by email opens the app. No foreign key: that can be before their profile. */
      lifterId: text("lifter_id").$type<AthleteID>(),
      groups: text("groups").array().notNull(),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.id] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
      uniqueIndex().on(table.email),
      uniqueIndex().on(table.lifterId),
      check("named_people_someone", sql`${table.email} is not null or ${table.lifterId} is not null`),
    ],
  )
  .enableRLS();

/** One row for each target a feature is on for. A feature with no row is off. */
export const featureTargets = topset
  .table(
    "feature_targets",
    {
      ...rowColumns(),
      feature: text("feature").notNull(),
      /** "everyone", "group:family", "person:per_…", or "percent" for a share of lifters. */
      target: text("target").notNull(),
      /** Lifters in 100, on the "percent" row alone. */
      percent: integer("percent"),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.feature, table.target] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
      uniqueIndex().on(table.feature, table.target),
    ],
  )
  .enableRLS();
