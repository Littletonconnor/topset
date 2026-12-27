// The lifter. One row per account; every other table's athlete_id points here.
import { boolean, check, doublePrecision, integer, jsonb, text, uuid } from "drizzle-orm/pg-core";
import type { Constraint, ExerciseNote } from "@topset/schema/athlete.ts";
import { sql } from "drizzle-orm";
import type { Weekday } from "@topset/schema/primitives.ts";
import { rowColumns } from "./columns.ts";
import { topset } from "./namespace.ts";
import type { AthleteID } from "@topset/schema/ids.ts";

export const athletes = topset
  .table(
    "athletes",
    {
      id: text("id").$type<AthleteID>().primaryKey(),
      /** The Supabase Auth user that signs in as this athlete. Null for seeded test athletes. */
      authUserId: uuid("auth_user_id").unique(),
      ...rowColumns(),
      displayName: text("display_name").notNull(),
      tz: text("tz").notNull(),
      experience: text("experience", { enum: ["new", "intermediate", "advanced"] }).notNull(),
      goal: text("goal", { enum: ["strength", "muscle", "general"] }).notNull(),
      /** False while experience and goal are defaults the lifter hasn't answered. */
      basicsAnswered: boolean("basics_answered").notNull().default(true),
      goalNote: text("goal_note"),
      schedule: jsonb("schedule").$type<{ days: Weekday[]; session_minutes: number }>().notNull(),
      constraints: jsonb("constraints").$type<Constraint[]>().notNull().default([]),
      exerciseNotes: jsonb("exercise_notes").$type<ExerciseNote[]>().notNull().default([]),
      bodyweightLb: doublePrecision("bodyweight_lb"),
      birthYear: integer("birth_year"),
      sex: text("sex", { enum: ["female", "male", "other"] }),
    },
    // athlete_id is on every row, here too, so one filter shape fits every table.
    (table) => [check("athletes_owner_is_self", sql`${table.athleteId} = ${table.id}`)],
  )
  .enableRLS();
