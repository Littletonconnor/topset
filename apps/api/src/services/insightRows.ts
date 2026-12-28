// Reading insights and suppressions: rows in the contract's shape, which
// insights still show, and which suppressions still hold. Expiry is worked
// out on read, from deps.now(), so nothing needs a scheduled job.
import type { Transaction } from "../db/client.ts";
import { and, eq, inArray, isNull } from "drizzle-orm";
import type { InsightID } from "@topset/schema/ids.ts";
import { KIND_OF_TEMPLATE } from "@topset/schema/insight.ts";
import type {
  Insight,
  InsightList,
  InsightSeries,
  InsightTemplate,
  InsightTopic,
  Suppression,
} from "@topset/schema/insight.ts";
import { insights, suppressions } from "../db/home.ts";
import type { Caller, Deps } from "./caller.ts";
import { instantOrNull, metaOf } from "./rows.ts";

/** Where a read runs: the database, or a write's transaction. */
export type Reader = Pick<Transaction, "select">;

export type InsightRow = typeof insights.$inferSelect;
type SuppressionRow = typeof suppressions.$inferSelect;

/** An unpinned persistent insight leaves the stack after this long without an update. */
export const STALE_AFTER_DAYS = 28;
const DAY_MS = 24 * 60 * 60_000;

export function toInsight(row: InsightRow): Insight {
  return {
    id: row.id,
    ...metaOf(row),
    connection_id: row.connectionId,
    author: row.author,
    template: row.template,
    kind: KIND_OF_TEMPLATE[row.template],
    topic: row.topic,
    lifecycle: row.lifecycle,
    headline: row.headline,
    body: row.body,
    figures: row.figures,
    action: row.action,
    question: row.question,
    status: row.status,
    pinned: row.pinned,
    outcome: row.outcome,
    expires_at: instantOrNull(row.expiresAt),
  };
}

/** Still showing now: active, not past its end, and not stale unless pinned. */
export function isLive(row: InsightRow, now: Date): boolean {
  if (row.status !== "active") {
    return false;
  }
  if (row.expiresAt !== null && row.expiresAt <= now) {
    return false;
  }
  return (
    row.pinned ||
    row.lifecycle.kind !== "persistent" ||
    now.getTime() - row.updatedAt.getTime() < STALE_AFTER_DAYS * DAY_MS
  );
}

/**
 * The caller's lifter's insights that still show, from every AI, newest first.
 * Pass a transaction to read inside it.
 */
export async function liveInsights(deps: Deps, caller: Caller, db: Reader = deps.db): Promise<InsightRow[]> {
  const rows = await db
    .select()
    .from(insights)
    .where(and(eq(insights.athleteId, caller.athleteId), eq(insights.status, "active"), isNull(insights.deletedAt)));
  const now = deps.now();
  return rows.filter((row) => isLive(row, now)).toSorted((a, b) => b.createdAt.getTime() - a.createdAt.getTime());
}

export async function insightsById(deps: Deps, caller: Caller, ids: readonly InsightID[]): Promise<InsightRow[]> {
  if (ids.length === 0) {
    return [];
  }
  return deps.db
    .select()
    .from(insights)
    .where(and(eq(insights.athleteId, caller.athleteId), inArray(insights.id, [...ids])));
}

export function toSuppression(row: SuppressionRow): Suppression {
  return {
    id: row.id,
    rule: row.rule,
    topic: row.topic,
    template: row.template,
    topic_kind: row.topicKind,
    series: row.series,
    until: instantOrNull(row.until),
    created_at: row.createdAt.toISOString(),
  };
}

/** Suppressions that still hold now. */
export async function activeSuppressions(deps: Deps, caller: Caller): Promise<Suppression[]> {
  const rows = await deps.db
    .select()
    .from(suppressions)
    .where(and(eq(suppressions.athleteId, caller.athleteId), isNull(suppressions.deletedAt)));
  const now = deps.now();
  return rows.filter((row) => row.until === null || row.until > now).map(toSuppression);
}

/** What Home and Settings list: insights from every AI, newest first, and the blocks the lifter's dismissals made. */
export async function homeInsights(deps: Deps, caller: Caller): Promise<InsightList> {
  const [rows, held] = await Promise.all([liveInsights(deps, caller), activeSuppressions(deps, caller)]);
  return { insights: rows.map(toInsight), suppressions: held };
}

const sameTopic = (a: InsightTopic | null, b: InsightTopic) => a !== null && a.kind === b.kind && a.id === b.id;

/** The suppression an insight about this would break, if any. */
export function blockedBy(
  held: readonly Suppression[],
  insight: { template: InsightTemplate; topic: InsightTopic; series: InsightSeries | null },
): Suppression | null {
  return (
    held.find(
      (rule) =>
        (rule.rule === "topic" && sameTopic(rule.topic, insight.topic)) ||
        (rule.rule === "template_topic_kind" &&
          rule.template === insight.template &&
          rule.topic_kind === insight.topic.kind) ||
        (rule.rule === "series" && insight.series !== null && rule.series === insight.series),
    ) ?? null
  );
}
