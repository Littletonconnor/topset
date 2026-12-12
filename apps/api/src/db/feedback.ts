// Feedback lifters send from Settings › Send feedback, one row per message,
// owned by the lifter who sent it. Row-level security with no policies keeps
// it out of Supabase's data API; only the API reads it, for the developer.
import { foreignKey, index, primaryKey, text } from "drizzle-orm/pg-core";
import type { FeedbackID } from "@topset/schema/ids.ts";
import { athletes } from "./athletes.ts";
import { instant, rowColumns } from "./columns.ts";
import { topset } from "./namespace.ts";

export const feedback = topset
  .table(
    "feedback",
    {
      id: text("id").$type<FeedbackID>().notNull(),
      ...rowColumns(),
      body: text("body").notNull(),
      appVersion: text("app_version").notNull(),
      device: text("device").notNull(),
      screen: text("screen"),
      sentAt: instant("sent_at").notNull(),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.id] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
      // list_feedback reads every lifter's, newest first.
      index().on(table.createdAt, table.id),
    ],
  )
  .enableRLS();
