// What the lifter does to an insight, from the phone's outbox. Each event is
// stored once by its id, and the ones that change something do it here:
// pin and unpin, a dismissal that blocks the topic for 28 days, show less
// that blocks the template for that kind of topic for 90 days, removing a
// series until the lifter adds it back, and a Question's answer. The server,
// not the AI, enforces these on every connection (RFC 0016, part 4).
import { and, eq } from "drizzle-orm";
import { SuppressionID } from "@topset/schema/ids.ts";
import type { InsightID } from "@topset/schema/ids.ts";
import type { InsightEventSpec } from "@topset/schema/insight.ts";
import { insightEvents, insights, suppressions } from "../db/home.ts";
import type { Caller, Deps } from "./caller.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { newId } from "./ids.ts";
import type { InsightRow } from "./insightRows.ts";
import { writeMeta } from "./rows.ts";
import type { Write } from "./writes.ts";

const DAY_MS = 24 * 60 * 60_000;
export const DISMISS_DAYS = 28;
export const SHOW_LESS_DAYS = 90;

type Change = Partial<Pick<InsightRow, "status" | "pinned" | "question">>;

const CHANGES: Partial<Record<InsightEventSpec["kind"], (row: InsightRow, event: InsightEventSpec) => Change>> = {
  pinned: () => ({ pinned: true }),
  unpinned: () => ({ pinned: false }),
  dismissed: () => ({ status: "dismissed", pinned: false }),
  removed_series: () => ({ status: "dismissed", pinned: false }),
  answered: (row, event) =>
    row.question === null ? {} : { question: { ...row.question, answer: event.answer, answered_at: event.at } },
};

type Rule = Pick<typeof suppressions.$inferInsert, "rule" | "topic" | "template" | "topicKind" | "series" | "until">;

const RULES: Partial<Record<InsightEventSpec["kind"], (row: InsightRow, now: Date) => Rule | null>> = {
  dismissed: (row, now) => ({ rule: "topic", topic: row.topic, until: new Date(now.getTime() + DISMISS_DAYS * DAY_MS) }),
  show_less: (row, now) => ({
    rule: "template_topic_kind",
    template: row.template,
    topicKind: row.topic.kind,
    until: new Date(now.getTime() + SHOW_LESS_DAYS * DAY_MS),
  }),
  removed_series: (row) => (row.series === null ? null : { rule: "series", series: row.series, until: null }),
};

async function apply({ tx, caller, now }: Write, row: InsightRow, event: InsightEventSpec) {
  const change = CHANGES[event.kind]?.(row, event) ?? {};
  if (Object.keys(change).length > 0) {
    await tx
      .update(insights)
      .set({ ...change, rev: row.rev + 1, updatedAt: now, updatedBy: caller.actor })
      .where(and(eq(insights.athleteId, caller.athleteId), eq(insights.id, row.id)));
  }
  const rule = RULES[event.kind]?.(row, now) ?? null;
  if (rule !== null) {
    await tx.insert(suppressions).values({ id: newId("sup", SuppressionID), ...writeMeta(caller, now), ...rule });
  }
}

/** Stores one event and applies it. A resent event id changes nothing. */
export async function recordInsightEvent(
  deps: Deps,
  caller: Caller,
  request: { readonly insightId: InsightID; readonly event: InsightEventSpec },
): Promise<Failure | null> {
  const { insightId, event } = request;
  const now = deps.now();
  return deps.db.transaction(async (tx) => {
    const [row] = await tx
      .select()
      .from(insights)
      .where(and(eq(insights.athleteId, caller.athleteId), eq(insights.id, insightId)));
    if (row === undefined) {
      return failure("not_found", { message: "No such insight.", fix: "Pull insights again." });
    }
    const stored = await tx
      .insert(insightEvents)
      .values({
        id: event.id,
        ...writeMeta(caller, now),
        insightId,
        connectionId: row.connectionId,
        kind: event.kind,
        answer: event.answer,
        at: new Date(event.at),
      })
      .onConflictDoNothing()
      .returning({ id: insightEvents.id });
    if (stored.length > 0) {
      await apply({ tx, caller, now }, row, event);
    }
    return null;
  });
}

/** Lifts a suppression early. Lifting one already gone changes nothing. */
export async function liftSuppression(deps: Deps, caller: Caller, id: SuppressionID): Promise<void> {
  const now = deps.now();
  await deps.db
    .update(suppressions)
    .set({ deletedAt: now, updatedAt: now, updatedBy: caller.actor })
    .where(and(eq(suppressions.athleteId, caller.athleteId), eq(suppressions.id, id)));
}
