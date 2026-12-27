// Insight: one finding a connected AI posts to the lifter's Home, drawn from
// nine native templates. The AI writes the words and names figures; Topset
// resolves the figures to its own numbers, freezes them and checks the words
// quote nothing else. Only MCP tools write insights; the lifter's pins,
// dismissals and answers arrive as InsightEvents.
import { z } from "zod";
import { rowMeta } from "./attribution.ts";
import { ConnectionID, InsightID, SuppressionID } from "./ids.ts";
import { Instant, LocalDate } from "./primitives.ts";
import { InsightAction, InsightFigure } from "./insightParts.ts";

export const InsightTemplate = z.enum([
  "observation",
  "trend",
  "comparison",
  "milestone",
  "recommendation",
  "attention",
  "check_in",
  "experiment",
  "question",
]);

/**
 * The five kinds a lifter sees, each with its own colour and mark: Next step
 * (blue), Heads up (orange), Win (green), Your numbers (indigo), Ask.
 */
export const InsightKind = z.enum(["next_step", "heads_up", "win", "your_numbers", "ask"]);

export const KIND_OF_TEMPLATE: Readonly<Record<InsightTemplate, InsightKind>> = {
  recommendation: "next_step",
  experiment: "next_step",
  attention: "heads_up",
  milestone: "win",
  trend: "your_numbers",
  comparison: "your_numbers",
  observation: "your_numbers",
  check_in: "your_numbers",
  question: "ask",
};

export const TopicKind = z.enum(["exercise", "muscle_group", "program", "sleep", "bodyweight", "consistency", "week"]);

/** What the finding is about: { kind: "exercise", id: "deadlift" }. Dismissing blocks the topic. */
export const InsightTopic = z.object({ kind: TopicKind, id: z.string().min(1).max(60) });

/** A recurring insight's series: each update replaces the last one in place. */
export const InsightSeries = z.enum([
  "weekly_check_in",
  "before_training",
  "after_training",
  "monthly",
  "end_of_block",
]);

/** Leaves the stack at the end of this local day, at most seven days away. */
export const TemporaryLifecycle = z.object({ kind: z.literal("temporary"), ends_on: LocalDate });
export const RecurringLifecycle = z.object({ kind: z.literal("recurring"), series: InsightSeries });
/** Stays until resolved; unpinned, it leaves after 28 days without an update. */
export const PersistentLifecycle = z.object({ kind: z.literal("persistent") });
export const Lifecycle = z.discriminatedUnion("kind", [TemporaryLifecycle, RecurringLifecycle, PersistentLifecycle]);

/** A Question's answers, and the lifter's once they tap one. */
export const InsightQuestion = z.object({
  answers: z.array(z.string().min(1).max(24)).min(2).max(4),
  answer: z.string().max(24).nullable(),
  answered_at: Instant.nullable(),
});

export const InsightStatus = z.enum(["active", "resolved", "dismissed", "expired", "replaced"]);

export const Insight = z.object({
  id: InsightID,
  ...rowMeta,
  connection_id: ConnectionID,
  /** "Claude", from the connection. */
  author: z.string().min(1).max(40),
  template: InsightTemplate,
  kind: InsightKind,
  topic: InsightTopic,
  lifecycle: Lifecycle,
  /** The hero sentence. Every number in it is one of the figures'. */
  headline: z.string().min(1).max(80),
  /** Room for the why, on large cards and the detail screen. */
  body: z.string().max(280).nullable(),
  /** Resolved and frozen by Topset. */
  figures: z.array(InsightFigure).max(3),
  /** The one action row at the bottom of the card; null for a Question, which answers in place. */
  action: InsightAction.nullable(),
  question: InsightQuestion.nullable(),
  status: InsightStatus,
  /** The lifter pinned it into their widgets. */
  pinned: z.boolean(),
  /** Why it ended, from resolve_insight. */
  outcome: z.string().max(140).nullable(),
  /** When a temporary insight leaves, or a persistent one unpinned. */
  expires_at: Instant.nullable(),
});

export const InsightEventKind = z.enum([
  "seen",
  "opened",
  "acted",
  "pinned",
  "unpinned",
  "not_now",
  "dismissed",
  "show_less",
  "answered",
  "removed_series",
]);

/** What the lifter did to an insight, sent through the outbox. */
export const InsightEventSpec = z.object({
  id: z.string().min(1).max(40),
  kind: InsightEventKind,
  /** The answer tapped, for answered. */
  answer: z.string().max(24).nullable(),
  at: Instant,
});

/** A block the lifter's dismissal put on future insights. Lifted at until, or early from Settings. */
export const Suppression = z.object({
  id: SuppressionID,
  rule: z.enum(["topic", "template_topic_kind", "series"]),
  topic: InsightTopic.nullable(),
  template: InsightTemplate.nullable(),
  topic_kind: TopicKind.nullable(),
  series: InsightSeries.nullable(),
  /** null: until the lifter adds the series back. */
  until: Instant.nullable(),
  created_at: Instant,
});

export const InsightList = z.object({ insights: z.array(Insight), suppressions: z.array(Suppression) });

export type InsightTemplate = z.infer<typeof InsightTemplate>;
export type InsightKind = z.infer<typeof InsightKind>;
export type InsightTopic = z.infer<typeof InsightTopic>;
export type InsightSeries = z.infer<typeof InsightSeries>;
export type Lifecycle = z.infer<typeof Lifecycle>;
export type Insight = z.infer<typeof Insight>;
export type InsightEventSpec = z.infer<typeof InsightEventSpec>;
export type Suppression = z.infer<typeof Suppression>;
export type InsightList = z.infer<typeof InsightList>;
