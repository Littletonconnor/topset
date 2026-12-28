// How the app behaves for one athlete, and the gyms they train in. Settings is
// one row per athlete; exactly one gym is the default, and every suggested load
// snaps to what it can load.
import { sql } from "drizzle-orm";
import {
  boolean,
  doublePrecision,
  foreignKey,
  integer,
  jsonb,
  primaryKey,
  text,
  uniqueIndex,
} from "drizzle-orm/pg-core";
import type { Notify, StepsLb } from "@topset/schema/athlete.ts";
import type { ExerciseID, GymID, SettingsID } from "@topset/schema/ids.ts";
import type { ProgressionRule } from "@topset/schema/program.ts";
import type { Equipment } from "@topset/schema/equipment.ts";
import type { z } from "zod";
import { athletes } from "./athletes.ts";
import { rowColumns } from "./columns.ts";
import { topset } from "./namespace.ts";

export const settings = topset
  .table(
    "settings",
    {
      id: text("id").$type<SettingsID>().notNull(),
      ...rowColumns(),
      restCompoundS: integer("rest_compound_s").notNull(),
      restAccessoryS: integer("rest_accessory_s").notNull(),
      restAutostart: boolean("rest_autostart").notNull(),
      rpePrompt: text("rpe_prompt", { enum: ["never", "working", "every"] }).notNull(),
      defaultProgression: jsonb("default_progression").$type<ProgressionRule>().notNull(),
      stepsLb: jsonb("steps_lb").$type<z.infer<typeof StepsLb>>().notNull(),
      suggestWarmups: boolean("suggest_warmups").notNull(),
      showLastTime: boolean("show_last_time").notNull(),
      keepAwake: boolean("keep_awake").notNull(),
      appearance: text("appearance", { enum: ["system", "light", "dark"] }).notNull(),
      haptics: text("haptics", { enum: ["full", "minimal", "off"] }).notNull(),
      sounds: boolean("sounds").notNull().default(true),
      notify: jsonb("notify").$type<z.infer<typeof Notify>>().notNull(),
      liveActivity: boolean("live_activity").notNull(),
      units: text("units", { enum: ["lb", "kg"] })
        .notNull()
        .default("lb"),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.id] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
      uniqueIndex()
        .on(table.athleteId)
        .where(sql`${table.deletedAt} is null`),
    ],
  )
  .enableRLS();

export const gyms = topset
  .table(
    "gyms",
    {
      id: text("id").$type<GymID>().notNull(),
      ...rowColumns(),
      name: text("name").notNull(),
      isDefault: boolean("is_default").notNull(),
      barLb: doublePrecision("bar_lb").notNull(),
      platesLb: jsonb("plates_lb").$type<number[]>().notNull(),
      dumbbells: jsonb("dumbbells").$type<{ min_lb: number; max_lb: number; step_lb: number }>().notNull(),
      machineStepLb: doublePrecision("machine_step_lb").notNull(),
      equipment: jsonb("equipment").$type<Equipment[]>().notNull(),
      ownEquipment: jsonb("own_equipment").$type<string[]>().notNull().default([]),
      removedExercises: jsonb("removed_exercises").$type<ExerciseID[]>().notNull().default([]),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.id] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
      uniqueIndex()
        .on(table.athleteId)
        .where(sql`${table.isDefault} and ${table.deletedAt} is null`),
    ],
  )
  .enableRLS();
