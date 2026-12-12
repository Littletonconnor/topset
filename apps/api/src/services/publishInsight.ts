// publish_insight and update_insight: an AI's finding, checked and stored in
// the lifter's AI stack. The lifter's dismissals, the stack's three slots and
// the daily limit are enforced here, on every connection, and every number in
// the words must be in the figures Topset resolved.
import { and, count, eq, gte } from "drizzle-orm";
import { InsightID } from "@topset/schema/ids.ts";
import type { InsightSeries } from "@topset/schema/insight.ts";
import { KIND_OF_TEMPLATE } from "@topset/schema/insight.ts";
import { InsightWriteOutput } from "@topset/schema/mcp/writeHome.ts";
import type { PublishInsightInput } from "@topset/schema/mcp/writeHome.ts";
import { addDays } from "@topset/training/weeks.ts";
import type { z } from "zod";
import { insights } from "../db/home.ts";
import type { Caller, Deps } from "./caller.ts";
import { writer } from "./caller.ts";
import { failure, isFailure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { newId } from "./ids.ts";
import { checkedContent } from "./insightContent.ts";
import type { Content } from "./insightContent.ts";
import { activeSuppressions, blockedBy, liveInsights } from "./insightRows.ts";
import type { InsightRow } from "./insightRows.ts";
import { readContext } from "./readContext.ts";
import { writeMeta } from "./rows.ts";
import { guardedWrite } from "./writeGuard.ts";
import type { Write } from "./writes.ts";
import { startOfLocalDay } from "./localTime.ts";

type Input = z.infer<typeof PublishInsightInput>;
type Output = z.input<typeof InsightWriteOutput>;

export const STACK_SLOTS = 3;
export const PUBLISHES_PER_DAY = 5;
const DAY_MS = 24 * 60 * 60_000;

/** Posts in the last 24 hours by this connection. */
export async function publishesToday(deps: Deps, caller: Caller): Promise<number> {
  const since = new Date(deps.now().getTime() - DAY_MS);
  const [row] = await deps.db
    .select({ n: count() })
    .from(insights)
    .where(
      and(
        eq(insights.athleteId, caller.athleteId),
        eq(insights.connectionId, writer(caller)),
        gte(insights.createdAt, since),
      ),
    );
  return row?.n ?? 0;
}

const seriesOf = (input: Pick<Input, "lifecycle">): InsightSeries | null =>
  input.lifecycle.kind === "recurring" ? input.lifecycle.series : null;

/** The first limit or dismissal this new insight would break. */
async function refusal(
  deps: Deps,
  caller: Caller,
  { input, live }: { readonly input: Input; readonly live: readonly InsightRow[] },
): Promise<Failure | null> {
  const blocked = blockedBy(await activeSuppressions(deps, caller), { ...input, series: seriesOf(input) });
  if (blocked !== null) {
    const until = blocked.until === null ? "until the lifter adds it back" : `until ${blocked.until.slice(0, 10)}`;
    return failure(
      "suppressed",
      {
        message: `The lifter dismissed this ${blocked.rule === "topic" ? "topic" : "kind of finding"}; it's blocked ${until}.`,
        fix: "Post about something else, or nothing.",
      },
      { suppression: blocked },
    );
  }
  const mine = writer(caller);
  const replacing = live.find(
    (row) => row.connectionId === mine && row.series !== null && row.series === seriesOf(input),
  );
  const unpinned = live.filter((row) => !row.pinned && row !== replacing);
  if (unpinned.length >= STACK_SLOTS) {
    const active = unpinned.map((row) => ({
      id: row.id,
      author: row.author,
      headline: row.headline,
      mine: row.connectionId === mine,
    }));
    return failure(
      "stack_full",
      {
        message: `The AI stack holds ${STACK_SLOTS} findings and is full.`,
        fix: "update_insight or resolve_insight one of yours first, or post nothing.",
      },
      { active },
    );
  }
  if ((await publishesToday(deps, caller)) >= PUBLISHES_PER_DAY) {
    return failure("rate_limited", {
      message: `${PUBLISHES_PER_DAY} posts a day is the most.`,
      fix: "Post again tomorrow.",
    });
  }
  if (input.template === "question" && live.some((row) => row.connectionId === mine && row.question?.answer === null)) {
    return failure("not_allowed", {
      message: "You already have a question waiting.",
      fix: "Wait for the lifter's answer.",
    });
  }
  return null;
}

function shapeProblem(input: Input, today: string): Failure | null {
  if (input.template === "question" && input.answers === undefined) {
    return failure("invalid_input", { message: "A question needs 2 to 4 answers.", fix: "Send answers." });
  }
  if (input.template !== "question" && input.answers !== undefined) {
    return failure("invalid_input", { message: "Only a question takes answers.", fix: "Leave answers out." });
  }
  if (
    input.lifecycle.kind === "temporary" &&
    (input.lifecycle.ends_on < today || input.lifecycle.ends_on > addDays(today, 7))
  ) {
    return failure("invalid_input", {
      message: "ends_on must be today or within 7 days.",
      fix: `Pick a date from ${today} to ${addDays(today, 7)}.`,
    });
  }
  return null;
}

interface Insert {
  readonly input: Input;
  readonly content: Content;
  readonly expiresAt: Date | null;
}

async function insertInsight({ tx, caller, now }: Write, { input, content, expiresAt }: Insert): Promise<Output> {
  const series = seriesOf(input);
  if (series !== null) {
    await tx
      .update(insights)
      .set({ status: "replaced", updatedAt: now, updatedBy: caller.actor })
      .where(
        and(
          eq(insights.athleteId, caller.athleteId),
          eq(insights.connectionId, writer(caller)),
          eq(insights.series, series),
          eq(insights.status, "active"),
        ),
      );
  }
  const id = newId("ins", InsightID);
  await tx.insert(insights).values({
    id,
    ...writeMeta(caller, now),
    connectionId: writer(caller),
    author: caller.actor.name,
    template: input.template,
    topic: input.topic,
    lifecycle: input.lifecycle,
    series,
    ...content,
    question: input.answers === undefined ? null : { answers: input.answers, answer: null, answered_at: null },
    status: "active",
    expiresAt,
  });
  return {
    status: "shown",
    change_id: null,
    app_link: null,
    message: "On the lifter's Home, in the AI stack.",
    warnings: [],
    insight_id: id,
    kind: KIND_OF_TEMPLATE[input.template],
    figures: content.figures,
  };
}

/** Checks, resolves and stores a new insight under the tool that asked; a recurring one replaces this connection's last in its series. */
export async function publishAs(
  deps: Deps,
  caller: Caller,
  { input, tool }: { readonly input: Input; readonly tool: "publish_insight" | "update_insight" },
): Promise<Output | Failure> {
  const context = await readContext(deps, caller);
  const live = await liveInsights(deps, caller);
  const problem = shapeProblem(input, context.today) ?? (await refusal(deps, caller, { input, live }));
  if (problem !== null) {
    return problem;
  }
  const content = await checkedContent(deps, caller, input);
  if (isFailure(content)) {
    return content;
  }
  const { lifecycle } = input;
  const expiresAt =
    lifecycle.kind === "temporary" ? startOfLocalDay(addDays(lifecycle.ends_on, 1), context.athlete.tz) : null;
  return guardedWrite(deps, caller, {
    output: InsightWriteOutput,
    tool,
    idempotencyKey: input.idempotency_key,
    input,
    run: async (write) => insertInsight(write, { input, content, expiresAt }),
  });
}

export async function publishInsight(deps: Deps, caller: Caller, input: Input): Promise<Output | Failure> {
  return publishAs(deps, caller, { input, tool: "publish_insight" });
}
