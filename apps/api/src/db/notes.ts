// Notes from the lifter or an AI, on a session, exercise, program, day or the athlete.
import { boolean, foreignKey, index, jsonb, primaryKey, text } from "drizzle-orm/pg-core";
import type { Report } from "@topset/schema/notes.ts";
import { athletes } from "./athletes.ts";
import { rowColumns } from "./columns.ts";
import { topset } from "./namespace.ts";
import type { NoteID } from "@topset/schema/ids.ts";

export const notes = topset
  .table(
    "notes",
    {
      id: text("id").$type<NoteID>().notNull(),
      ...rowColumns(),
      targetType: text("target_type", { enum: ["session", "exercise", "program", "day", "athlete"] }).notNull(),
      targetId: text("target_id").notNull(),
      kind: text("kind", { enum: ["note", "check_in", "debrief", "block_review"] }).notNull(),
      body: text("body").notNull(),
      pinned: boolean("pinned").notNull().default(false),
      report: jsonb("report").$type<Report>(),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.id] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
      index().on(table.athleteId, table.targetType, table.targetId),
    ],
  )
  .enableRLS();
