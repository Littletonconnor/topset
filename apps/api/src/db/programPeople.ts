// The same program run with friends: the links a lifter sent for one of their
// programs, and who runs it together. Each person's row names their own copy
// of the program, so nothing here points at another lifter's rows.
import { foreignKey, index, primaryKey, text } from "drizzle-orm/pg-core";
import type { ProgramID } from "@topset/schema/ids.ts";
import { athletes } from "./athletes.ts";
import { rowColumns } from "./columns.ts";
import { topset } from "./namespace.ts";

/** A link athlete_id sent for program_id. The phone makes the code, so it can be sent at once. */
export const programLinks = topset
  .table(
    "program_links",
    {
      ...rowColumns(),
      code: text("code").notNull().unique(),
      programId: text("program_id").$type<ProgramID>().notNull(),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.code] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
    ],
  )
  .enableRLS();

/** athlete_id runs program_id, their own copy, together with everyone else in the group. */
export const programPeople = topset
  .table(
    "program_people",
    {
      ...rowColumns(),
      programId: text("program_id").$type<ProgramID>().notNull(),
      /** The code of the link the group started from. */
      groupCode: text("group_code").notNull(),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.programId] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
      index().on(table.groupCode),
    ],
  )
  .enableRLS();
