// Who trains without paying, chosen by Topset's developer: family for good, a
// tester for some months. One row for each target, matched by services/people.ts.
import { foreignKey, integer, primaryKey, text, uniqueIndex } from "drizzle-orm/pg-core";
import { athletes } from "./athletes.ts";
import { instant, rowColumns } from "./columns.ts";
import { topset } from "./namespace.ts";

export const freeAccess = topset
  .table(
    "free_access",
    {
      ...rowColumns(),
      /** "group:family", "person:per_…", or "everyone" for all who joined before a time. */
      target: text("target").notNull(),
      /** Counted from the later of the day it was given and the day they joined. Null has no end. */
      months: integer("months"),
      /** On the "everyone" row alone. */
      joinedBefore: instant("joined_before"),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.target] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
      uniqueIndex().on(table.target),
    ],
  )
  .enableRLS();
