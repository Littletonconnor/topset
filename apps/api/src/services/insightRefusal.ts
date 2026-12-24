// The limits a new insight must fit: the lifter's dismissals, Your progress's
// three slots, the daily posting limit and one open question per connection.
import { and, count, eq, gte } from "drizzle-orm";
import type { InsightSeries } from "@topset/schema/insight.ts";
import type { PublishInsightInput } from "@topset/schema/mcp/writeHome.ts";
import type { z } from "zod";
import { insights } from "../db/home.ts";
import type { Caller, Deps } from "./caller.ts";
import { writer } from "./caller.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { activeSuppressions, blockedBy } from "./insightRows.ts";
import type { InsightRow, Reader } from "./insightRows.ts";

type Input = z.infer<typeof PublishInsightInput>;

export const STACK_SLOTS = 3;
export const PUBLISHES_PER_DAY = 5;
const DAY_MS = 24 * 60 * 60_000;

/** Posts in the last 24 hours by this connection. Pass a transaction to count inside it. */
export async function publishesToday(deps: Deps, caller: Caller, db: Reader = deps.db): Promise<number> {
  const since = new Date(deps.now().getTime() - DAY_MS);
  const [row] = await db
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

export const seriesOf = (input: Pick<Input, "lifecycle">): InsightSeries | null =>
  input.lifecycle.kind === "recurring" ? input.lifecycle.series : null;

/** The first limit or dismissal this new insight would break. */
export async function insightRefusal(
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
  return limitRefusal(caller, { input, live, posted: await publishesToday(deps, caller) });
}

/** The stack's slots, the daily limit and one open question, given what is live and posted today. */
export function limitRefusal(
  caller: Caller,
  { input, live, posted }: { readonly input: Input; readonly live: readonly InsightRow[]; readonly posted: number },
): Failure | null {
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
        message: `Your progress holds ${STACK_SLOTS} AI findings and is full.`,
        fix: "update_insight or resolve_insight one of yours first, or post nothing.",
      },
      { active },
    );
  }
  if (posted >= PUBLISHES_PER_DAY) {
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
