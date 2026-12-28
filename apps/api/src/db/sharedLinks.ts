// What a link looks like where it is sent: its picture, drawn on the phone,
// and for a finished workout or a PR the words on its page. A code is public,
// as the link is; row-level security with no policies keeps the tables out of
// Supabase's data API.
import { foreignKey, jsonb, primaryKey, text } from "drizzle-orm/pg-core";
import type { SessionID } from "@topset/schema/ids.ts";
import type { WorkoutLinkLine, WorkoutLinkSpec } from "@topset/schema/sharedLinks.ts";
import { athletes } from "./athletes.ts";
import { bytes, rowColumns } from "./columns.ts";
import { topset } from "./namespace.ts";

/** The picture of athlete_id's friend link, or of a program or workout they sent, by the link's code. */
export const linkPictures = topset
  .table(
    "link_pictures",
    {
      ...rowColumns(),
      code: text("code").notNull().unique(),
      /** Made from the bytes, so a new picture has a new address. */
      version: text("version").notNull(),
      jpeg: bytes("jpeg").notNull(),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.code] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
    ],
  )
  .enableRLS();

/**
 * A workout or PR athlete_id sent. The workout may still be on its way up, so
 * session_id is no foreign key; the link stops once the workout is deleted.
 */
export const workoutLinks = topset
  .table(
    "workout_links",
    {
      ...rowColumns(),
      code: text("code").notNull().unique(),
      sessionId: text("session_id").$type<SessionID>().notNull(),
      kind: text("kind").$type<WorkoutLinkSpec["kind"]>().notNull(),
      name: text("name").notNull(),
      detail: text("detail"),
      lines: jsonb("lines").$type<WorkoutLinkLine[]>().notNull(),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.code] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
    ],
  )
  .enableRLS();
