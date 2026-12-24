// publish_insight and update_insight: an AI's finding, checked and stored in
// Your progress on the lifter's Home. The lifter's dismissals, the stack's three slots and
// the daily limit are enforced here, on every connection, and every number in
// the words must be in the figures Topset resolved.
import { and, eq, sql } from "drizzle-orm";
import { InsightID } from "@topset/schema/ids.ts";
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
import { insightRefusal, limitRefusal, publishesToday, seriesOf } from "./insightRefusal.ts";
import { liveInsights } from "./insightRows.ts";
import { readContext } from "./readContext.ts";
import { writeMeta } from "./rows.ts";
import { guardedWrite } from "./writeGuard.ts";
import type { Write } from "./writes.ts";
import { startOfLocalDay } from "./localTime.ts";

type Input = z.infer<typeof PublishInsightInput>;
type Output = z.input<typeof InsightWriteOutput>;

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
    message: "On the lifter's Home, as a row in Your progress.",
    warnings: [],
    insight_id: id,
    kind: KIND_OF_TEMPLATE[input.template],
    figures: content.figures,
  };
}

/**
 * The limits again, inside the write and under a lock on the lifter's
 * insights, so two AIs posting at once can't both take the last slot.
 */
async function recheckLimits(deps: Deps, { tx, caller }: Write, input: Input): Promise<Failure | null> {
  await tx.execute(sql`select pg_advisory_xact_lock(hashtext(${`insights:${caller.athleteId}`}))`);
  const live = await liveInsights(deps, caller, tx);
  return limitRefusal(caller, { input, live, posted: await publishesToday(deps, caller, tx) });
}

/** Checks, resolves and stores a new insight under the tool that asked; a recurring one replaces this connection's last in its series. */
export async function publishAs(
  deps: Deps,
  caller: Caller,
  { input, tool }: { readonly input: Input; readonly tool: "publish_insight" | "update_insight" },
): Promise<Output | Failure> {
  const context = await readContext(deps, caller);
  const live = await liveInsights(deps, caller);
  const problem = shapeProblem(input, context.today) ?? (await insightRefusal(deps, caller, { input, live }));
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
    run: async (write) =>
      (await recheckLimits(deps, write, input)) ?? insertInsight(write, { input, content, expiresAt }),
  });
}

export async function publishInsight(deps: Deps, caller: Caller, input: Input): Promise<Output | Failure> {
  return publishAs(deps, caller, { input, tool: "publish_insight" });
}
