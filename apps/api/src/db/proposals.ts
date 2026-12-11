// AI drafts. Nothing in a proposal reaches the plan until the lifter accepts
// it; the payload is stored exactly as the AI sent it, the diff as the card draws it.
import { sql } from "drizzle-orm";
import { boolean, foreignKey, index, jsonb, primaryKey, text, uniqueIndex } from "drizzle-orm/pg-core";
import type { Actor } from "@topset/schema/attribution.ts";
import type { Diff } from "@topset/schema/audit.ts";
import type { ConnectionID, ProgramID, ProposalID, VersionID } from "@topset/schema/ids.ts";
import { athletes } from "./athletes.ts";
import { instant, rowColumns } from "./columns.ts";
import { topset } from "./namespace.ts";

export const PROPOSAL_KINDS = ["new_program", "program_change", "session_adjustment"] as const;
export const PROPOSAL_STATUSES = [
  "pending",
  "accepted",
  "rejected",
  "superseded",
  "stale",
  "withdrawn",
  "expired",
] as const;

export const proposals = topset
  .table(
    "proposals",
    {
      id: text("id").$type<ProposalID>().notNull(),
      ...rowColumns(),
      connectionId: text("connection_id").$type<ConnectionID>().notNull(),
      author: jsonb("author").$type<Actor>().notNull(),
      kind: text("kind", { enum: PROPOSAL_KINDS }).notNull(),
      programId: text("program_id").$type<ProgramID>(),
      baseVersionId: text("base_version_id").$type<VersionID>(),
      /** What one pending proposal per connection is counted over: a program id, "new", or a session date. */
      subject: text("subject").notNull(),
      title: text("title").notNull(),
      reason: text("reason").notNull(),
      payload: jsonb("payload").notNull(),
      diff: jsonb("diff").$type<Diff>().notNull(),
      warnings: jsonb("warnings").$type<string[]>().notNull().default([]),
      status: text("status", { enum: PROPOSAL_STATUSES }).notNull(),
      decidedAt: instant("decided_at"),
      decidedBy: jsonb("decided_by").$type<Actor>(),
      decisionNote: text("decision_note"),
      editedByUser: boolean("edited_by_user").notNull().default(false),
      resultVersionId: text("result_version_id").$type<VersionID>(),
      expiresAt: instant("expires_at").notNull(),
      idempotencyKey: text("idempotency_key").notNull(),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.id] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
      uniqueIndex("proposals_one_pending")
        .on(table.athleteId, table.connectionId, table.kind, table.subject)
        .where(sql`status = 'pending'`),
      index().on(table.athleteId, table.status, table.createdAt),
      index().on(table.athleteId, table.connectionId, table.createdAt),
    ],
  )
  .enableRLS();
