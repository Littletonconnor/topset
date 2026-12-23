// Exercises a lifter made. Same fields as a catalog row, so the math reads
// them the same way; the catalog itself ships in @topset/catalog, not here.
import { foreignKey, jsonb, primaryKey, text } from "drizzle-orm/pg-core";
import type { CustomExerciseID } from "@topset/schema/ids.ts";
import type { Equipment } from "@topset/schema/equipment.ts";
import type { Muscle } from "@topset/schema/vocab.ts";
import type { CustomExerciseSpec } from "@topset/schema/exercise.ts";
import { athletes } from "./athletes.ts";
import { rowColumns } from "./columns.ts";
import { topset } from "./namespace.ts";

type Spec = CustomExerciseSpec;

export const customExercises = topset
  .table(
    "custom_exercises",
    {
      id: text("id").$type<CustomExerciseID>().notNull(),
      ...rowColumns(),
      name: text("name").notNull(),
      aliases: jsonb("aliases").$type<string[]>().notNull(),
      movementPattern: text("movement_pattern").$type<Spec["movement_pattern"]>().notNull(),
      primaryMuscles: jsonb("primary_muscles").$type<Muscle[]>().notNull(),
      secondaryMuscles: jsonb("secondary_muscles").$type<Muscle[]>().notNull(),
      equipment: jsonb("equipment").$type<Equipment[]>().notNull(),
      loadingType: text("loading_type").$type<Spec["loading_type"]>().notNull(),
      mechanic: text("mechanic").$type<Spec["mechanic"]>().notNull(),
      laterality: text("laterality").$type<Spec["laterality"]>().notNull(),
      tracking: text("tracking").$type<Spec["tracking"]>().notNull(),
      icon: text("icon").$type<Spec["icon"]>().notNull(),
      equipmentBadge: text("equipment_badge").$type<Spec["equipment_badge"]>().notNull(),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.id] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
    ],
  )
  .enableRLS();
