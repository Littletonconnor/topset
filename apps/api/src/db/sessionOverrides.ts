// Per-week overrides: one planned session changed for one week only. They
// belong to a program but never to a version, so undo soft-deletes the row.
import { foreignKey, index, integer, jsonb, primaryKey, text } from "drizzle-orm/pg-core";
import type { AdjustOp } from "@topset/schema/changes.ts";
import type { ProgramID, ProposalID, SessionOverrideID } from "@topset/schema/ids.ts";
import { athletes } from "./athletes.ts";
import { rowColumns } from "./columns.ts";
import { topset } from "./namespace.ts";
import { programs } from "./programs.ts";

export const sessionOverrides = topset
  .table(
    "session_overrides",
    {
      id: text("id").$type<SessionOverrideID>().notNull(),
      ...rowColumns(),
      programId: text("program_id").$type<ProgramID>().notNull(),
      week: integer("week").notNull(),
      dayKey: text("day_key").notNull(),
      changes: jsonb("changes").$type<AdjustOp[]>().notNull(),
      proposalId: text("proposal_id").$type<ProposalID>(),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.id] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
      foreignKey({ columns: [table.athleteId, table.programId], foreignColumns: [programs.athleteId, programs.id] }),
      index().on(table.athleteId, table.programId),
    ],
  )
  .enableRLS();
