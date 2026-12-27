// The challenges that start themselves: who has which one on, and the months
// each lifter has finished. Weeks aren't stored; they are read from training.
// Row-level security with no policies keeps both out of Supabase's data API.
import { boolean, date, doublePrecision, foreignKey, integer, primaryKey, text } from "drizzle-orm/pg-core";
import type { AutomaticKind } from "@topset/schema/automaticChallenges.ts";
import { athletes } from "./athletes.ts";
import { rowColumns } from "./columns.ts";
import { topset } from "./namespace.ts";

/** Whether athlete_id has a kind on. A row that never started is a no to a friend's. */
export const automaticChallenges = topset
  .table(
    "automatic_challenges",
    {
      ...rowColumns(),
      kind: text("kind").$type<AutomaticKind>().notNull(),
      /** The first day that counts, a Monday or the 1st; null when it was never on. */
      startsOn: date("starts_on", { mode: "string" }),
      /** The day it was turned off; null while it is on. */
      offOn: date("off_on", { mode: "string" }),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.kind] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
    ],
  )
  .enableRLS();

/** How one month of a kind went for athlete_id among their own friends, stored once. */
export const automaticMonths = topset
  .table(
    "automatic_months",
    {
      ...rowColumns(),
      kind: text("kind").$type<AutomaticKind>().notNull(),
      /** The 1st of the month. */
      month: date("month", { mode: "string" }).notNull(),
      won: boolean("won").notNull(),
      /** Weeks won, of the weeks with a result; null for a monthly kind. */
      weeksWon: integer("weeks_won"),
      weeks: integer("weeks"),
      /** The seconds or new bests; null for a weekly kind, or with none. */
      score: doublePrecision("score"),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.kind, table.month] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
    ],
  )
  .enableRLS();
