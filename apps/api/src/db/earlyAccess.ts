// Emails left on gettopset.app for the day Topset is out. The one table no
// lifter owns: whoever leaves an email has no account, so the email is the key.
// Row-level security with no policies keeps it out of Supabase's data API.
import { index, text } from "drizzle-orm/pg-core";
import type { JoinedFrom } from "@topset/schema/earlyAccess.ts";
import { instant } from "./columns.ts";
import { topset } from "./namespace.ts";

export const earlyAccess = topset
  .table(
    "early_access",
    {
      /** Lower case, so one person is on the list once. */
      email: text("email").primaryKey(),
      /** The network whose link brought them. Null for any other way in. */
      joinedFrom: text("joined_from").$type<JoinedFrom>(),
      createdAt: instant("created_at").notNull(),
    },
    // Read newest first, and counted by the day.
    (table) => [index().on(table.createdAt, table.email)],
  )
  .enableRLS();
