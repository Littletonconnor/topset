// Programs and their frozen versions. A version is never edited: every change
// writes the next number, so the days live in one JSON document per version.
import { foreignKey, integer, jsonb, primaryKey, text, boolean, date, unique } from "drizzle-orm/pg-core";
import type { Deload, ProgramDay, ProgressionRule } from "@topset/schema/program.ts";
import type { ProgramPhase } from "@topset/schema/programPhase.ts";
import type { ProgramResume } from "@topset/schema/programResume.ts";
import { athletes } from "./athletes.ts";
import { rowColumns } from "./columns.ts";
import { topset } from "./namespace.ts";
import type { ProgramID, ProposalID, VersionID } from "@topset/schema/ids.ts";

export const programs = topset
  .table(
    "programs",
    {
      id: text("id").$type<ProgramID>().notNull(),
      ...rowColumns(),
      name: text("name").notNull(),
      goal: text("goal", { enum: ["strength", "muscle", "general"] }).notNull(),
      status: text("status", { enum: ["draft", "active", "inactive", "ended"] }).notNull(),
      currentVersionId: text("current_version_id").$type<VersionID>().notNull(),
      startedOn: date("started_on", { mode: "string" }),
      endedOn: date("ended_on", { mode: "string" }),
      resumes: jsonb("resumes").$type<ProgramResume[]>().notNull().default([]),
      /** Which phase of a longer program this is; null for a program with one. */
      phase: jsonb("phase").$type<ProgramPhase>(),
      origin: text("origin", { enum: ["built", "ai", "import"] }).notNull(),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.id] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
    ],
  )
  .enableRLS();

export const programVersions = topset
  .table(
    "program_versions",
    {
      id: text("id").$type<VersionID>().notNull(),
      ...rowColumns(),
      programId: text("program_id").$type<ProgramID>().notNull(),
      number: integer("number").notNull(),
      parentVersionId: text("parent_version_id").$type<VersionID>(),
      weeks: integer("weeks").notNull(),
      deload: jsonb("deload").$type<Deload>(),
      ramp: boolean("ramp").notNull().default(false),
      schedule: text("schedule", { enum: ["set_days", "any_days"] })
        .notNull()
        .default("set_days"),
      progression: jsonb("progression").$type<ProgressionRule>().notNull(),
      effectiveFromWeek: integer("effective_from_week").notNull(),
      reason: text("reason"),
      proposalId: text("proposal_id").$type<ProposalID>(),
      editedByUser: boolean("edited_by_user").notNull().default(false),
      days: jsonb("days").$type<ProgramDay[]>().notNull(),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.id] }),
      unique().on(table.athleteId, table.programId, table.number),
      foreignKey({
        columns: [table.athleteId, table.programId],
        foreignColumns: [programs.athleteId, programs.id],
      }),
    ],
  )
  .enableRLS();
