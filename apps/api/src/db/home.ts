// Home (RFC 0016): the lifter's layout, their goals, the AI's insights, what
// the lifter did to each insight, and the suppressions dismissals leave
// behind. Every table is the lifter's; only insights are written by an AI.
import { boolean, foreignKey, index, jsonb, primaryKey, text } from "drizzle-orm/pg-core";
import type { Cadence, HomeItem } from "@topset/schema/home.ts";
import type { ConnectionID, InsightID, LifterGoalID, SuppressionID } from "@topset/schema/ids.ts";
import type {
  InsightEventKind,
  InsightQuestion,
  InsightSeries,
  InsightStatus,
  InsightTemplate,
  InsightTopic,
  Lifecycle,
  Suppression,
} from "@topset/schema/insight.ts";
import type { InsightAction, InsightFigure } from "@topset/schema/insightParts.ts";
import type { GoalTarget } from "@topset/schema/lifterGoal.ts";
import type { z } from "zod";
import { athletes } from "./athletes.ts";
import { instant, rowColumns } from "./columns.ts";
import { topset } from "./namespace.ts";

/** One row per athlete: the whole layout, replaced on each push. */
export const homeLayouts = topset
  .table(
    "home_layouts",
    {
      ...rowColumns(),
      items: jsonb("items").$type<HomeItem[]>().notNull(),
      editedAt: instant("edited_at"),
      cadences: jsonb("cadences").$type<Cadence[]>().notNull(),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
    ],
  )
  .enableRLS();

export const goals = topset
  .table(
    "goals",
    {
      id: text("id").$type<LifterGoalID>().notNull(),
      ...rowColumns(),
      target: jsonb("target").$type<GoalTarget>().notNull(),
      by: text("by"),
      status: text("status", { enum: ["active", "reached", "removed"] }).notNull(),
      reachedAt: instant("reached_at"),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.id] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
    ],
  )
  .enableRLS();

export const insights = topset
  .table(
    "insights",
    {
      id: text("id").$type<InsightID>().notNull(),
      ...rowColumns(),
      connectionId: text("connection_id").$type<ConnectionID>().notNull(),
      author: text("author").notNull(),
      template: text("template").$type<InsightTemplate>().notNull(),
      topic: jsonb("topic").$type<InsightTopic>().notNull(),
      lifecycle: jsonb("lifecycle").$type<Lifecycle>().notNull(),
      /** The recurring series, copied out of lifecycle so a series update finds its row. */
      series: text("series").$type<InsightSeries>(),
      headline: text("headline").notNull(),
      body: text("body"),
      figures: jsonb("figures").$type<InsightFigure[]>().notNull(),
      action: jsonb("action").$type<InsightAction>(),
      question: jsonb("question").$type<z.infer<typeof InsightQuestion>>(),
      status: text("status").$type<z.infer<typeof InsightStatus>>().notNull(),
      pinned: boolean("pinned").notNull().default(false),
      outcome: text("outcome"),
      expiresAt: instant("expires_at"),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.id] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
      index().on(table.athleteId, table.status),
    ],
  )
  .enableRLS();

export const insightEvents = topset
  .table(
    "insight_events",
    {
      /** The phone's id for the event, so a resend stores it once. */
      id: text("id").notNull(),
      ...rowColumns(),
      insightId: text("insight_id").$type<InsightID>().notNull(),
      /** The insight's author, so get_home_context reads one connection's feedback. */
      connectionId: text("connection_id").$type<ConnectionID>().notNull(),
      kind: text("kind").$type<z.infer<typeof InsightEventKind>>().notNull(),
      answer: text("answer"),
      at: instant("at").notNull(),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.id] }),
      foreignKey({ columns: [table.athleteId, table.insightId], foreignColumns: [insights.athleteId, insights.id] }),
      index().on(table.athleteId, table.connectionId, table.createdAt),
    ],
  )
  .enableRLS();

export const suppressions = topset
  .table(
    "suppressions",
    {
      id: text("id").$type<SuppressionID>().notNull(),
      ...rowColumns(),
      rule: text("rule").$type<Suppression["rule"]>().notNull(),
      topic: jsonb("topic").$type<InsightTopic>(),
      template: text("template").$type<InsightTemplate>(),
      topicKind: text("topic_kind").$type<InsightTopic["kind"]>(),
      series: text("series").$type<InsightSeries>(),
      until: instant("until"),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.id] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
    ],
  )
  .enableRLS();
