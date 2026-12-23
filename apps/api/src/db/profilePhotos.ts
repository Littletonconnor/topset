// The profile photo a lifter shows their friends (RFC 0030): one small JPEG,
// there only while they show it. Row-level security with no policies keeps it
// out of Supabase's data API.
import { foreignKey, primaryKey, text } from "drizzle-orm/pg-core";
import { athletes } from "./athletes.ts";
import { bytes, rowColumns } from "./columns.ts";
import { topset } from "./namespace.ts";

export const profilePhotos = topset
  .table(
    "profile_photos",
    {
      ...rowColumns(),
      /** Made from the bytes, so a phone knows whether its copy is current. */
      version: text("version").notNull(),
      jpeg: bytes("jpeg").notNull(),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
    ],
  )
  .enableRLS();
