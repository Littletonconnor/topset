// update_insight and resolve_insight: an AI changes or ends one of its own
// insights. An update keeps the insight's place and pin; a series update with
// nothing current starts the series as a new check-in.
import { and, eq } from "drizzle-orm";
import type { InsightID } from "@topset/schema/ids.ts";
import { KIND_OF_TEMPLATE } from "@topset/schema/insight.ts";
import type { InsightSeries } from "@topset/schema/insight.ts";
import { InsightWriteOutput, ResolveInsightOutput } from "@topset/schema/mcp/writeHome.ts";
import type { ResolveInsightInput, UpdateInsightInput } from "@topset/schema/mcp/writeHome.ts";
import type { z } from "zod";
import { insights } from "../db/home.ts";
import type { Caller, Deps } from "./caller.ts";
import { writer } from "./caller.ts";
import { failure, isFailure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { checkedContent } from "./insightContent.ts";
import { activeSuppressions, blockedBy, insightsById, liveInsights } from "./insightRows.ts";
import type { InsightRow } from "./insightRows.ts";
import { publishAs } from "./publishInsight.ts";
import { guardedWrite } from "./writeGuard.ts";

type UpdateInput = z.infer<typeof UpdateInsightInput>;
type Output = z.input<typeof InsightWriteOutput>;
type ResolveInput = z.infer<typeof ResolveInsightInput>;

const NOT_YOURS = {
  message: "No active insight of yours with that id.",
  fix: "Use an id from get_home_context where mine is true.",
};

interface Target {
  readonly insight_id?: InsightID | undefined;
  readonly series?: UpdateInput["series"];
  readonly statuses?: readonly InsightRow["status"][];
}

async function target(
  deps: Deps,
  caller: Caller,
  { insight_id, series, statuses = ["active"] }: Target,
): Promise<InsightRow | null> {
  const mine = writer(caller);
  if (insight_id !== undefined) {
    const [row] = await insightsById(deps, caller, [insight_id]);
    return row?.connectionId === mine && statuses.includes(row.status) ? row : null;
  }
  const live = await liveInsights(deps, caller);
  return live.find((row) => row.connectionId === mine && row.series === series) ?? null;
}

export async function updateInsight(deps: Deps, caller: Caller, input: UpdateInput): Promise<Output | Failure> {
  const row = await target(deps, caller, input);
  if (row === null) {
    return input.series === undefined
      ? failure("not_found", NOT_YOURS)
      : startSeries(deps, caller, { ...input, series: input.series });
  }
  const blocked = blockedBy(await activeSuppressions(deps, caller), {
    template: row.template,
    topic: row.topic,
    series: row.series,
  });
  if (blocked !== null) {
    return failure("suppressed", {
      message: "The lifter dismissed this; it can't be updated.",
      fix: "resolve_insight it instead.",
    });
  }
  const content = await checkedContent(deps, caller, { ...input, template: row.template, kept: row.action });
  if (isFailure(content)) {
    return content;
  }
  return guardedWrite(deps, caller, {
    output: InsightWriteOutput,
    tool: "update_insight",
    idempotencyKey: input.idempotency_key,
    input,
    run: async ({ tx, now }) => {
      await tx
        .update(insights)
        .set({ ...content, rev: row.rev + 1, updatedAt: now, updatedBy: caller.actor })
        .where(and(eq(insights.athleteId, caller.athleteId), eq(insights.id, row.id)));
      return {
        status: "shown" as const,
        change_id: null,
        app_link: null,
        message: "Updated in place on the lifter's Home.",
        warnings: [],
        insight_id: row.id,
        kind: KIND_OF_TEMPLATE[row.template],
        figures: content.figures,
      };
    },
  });
}

/** A series update with nothing current starts the series as a check-in. */
async function startSeries(
  deps: Deps,
  caller: Caller,
  input: UpdateInput & { readonly series: InsightSeries },
): Promise<Output | Failure> {
  const { insight_id: _, series, ...rest } = input;
  const lifecycle = { kind: "recurring" as const, series };
  return publishAs(deps, caller, {
    input: { ...rest, template: "check_in", topic: { kind: "week", id: series }, lifecycle },
    tool: "update_insight",
  });
}

export async function resolveInsight(
  deps: Deps,
  caller: Caller,
  input: ResolveInput,
): Promise<z.input<typeof ResolveInsightOutput> | Failure> {
  // A resolved one too, so a retried call replays instead of failing.
  const row = await target(deps, caller, { insight_id: input.insight_id, statuses: ["active", "resolved"] });
  if (row === null) {
    return failure("not_found", NOT_YOURS);
  }
  return guardedWrite(deps, caller, {
    output: ResolveInsightOutput,
    tool: "resolve_insight",
    idempotencyKey: input.idempotency_key,
    input,
    run: async ({ tx, now }) => {
      await tx
        .update(insights)
        .set({ status: "resolved", outcome: input.reason, rev: row.rev + 1, updatedAt: now, updatedBy: caller.actor })
        .where(and(eq(insights.athleteId, caller.athleteId), eq(insights.id, row.id)));
      return {
        status: "resolved" as const,
        change_id: null,
        app_link: null,
        message: "It left the lifter's Home.",
        warnings: [],
        insight_id: row.id,
      };
    },
  });
}
