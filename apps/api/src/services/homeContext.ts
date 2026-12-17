// get_home_context: the one read before any Home write. What is due, the
// lifter's stage, what they keep on Home, every AI's live insights, what the
// lifter did to this connection's insights since it last asked, the
// dismissals it must respect, goals and limits left. Asking moves this
// connection's "last asked" mark, so feedback is never repeated.
import { and, count, eq, gt, gte, isNull, min } from "drizzle-orm";
import type { BuiltInWidget, HomeItem } from "@topset/schema/home.ts";
import type { ConnectionID } from "@topset/schema/ids.ts";
import type { Insight } from "@topset/schema/insight.ts";
import type { LifterGoal } from "@topset/schema/lifterGoal.ts";
import type { GetHomeContextOutput } from "@topset/schema/mcp/writeHome.ts";
import type { z } from "zod";
import { aiConnections } from "../db/connections.ts";
import { insightEvents, insights } from "../db/home.ts";
import { sessions } from "../db/sessions.ts";
import type { Caller, Deps } from "./caller.ts";
import { hasScope, writer } from "./caller.ts";
import { exerciseById } from "./catalog.ts";
import { loadText, plural } from "./display.ts";
import { dueItems, stageOf } from "./homeDue.ts";
import { cadencesOf, listGoals } from "./homeLayout.ts";
import { activeSuppressions, liveInsights, toInsight } from "./insightRows.ts";
import { blockOf, localDate } from "./periods.ts";
import { getActiveProgram } from "./programs.ts";
import { PUBLISHES_PER_DAY, STACK_SLOTS, publishesToday } from "./insightRefusal.ts";
import { envelope, readContext } from "./readContext.ts";

type Output = z.input<typeof GetHomeContextOutput>;

function one(widget: BuiltInWidget, size: HomeItem["size"]) {
  const exercises = (widget.exercise_ids ?? []).flatMap((id) => {
    const exercise = exerciseById(id);
    return exercise === undefined ? [] : [{ id: exercise.id, name: exercise.name }];
  });
  return { type: widget.type, size, exercise: exercises[0] ?? null, exercises };
}

function widgetsOf(items: readonly HomeItem[]): Output["widgets"] {
  return items.flatMap((item) => {
    if (item.kind === "widget") {
      return [one(item.widget, item.size)];
    }
    return item.kind === "stack" ? item.widgets.map((widget) => one(widget, item.size)) : [];
  });
}

async function logFacts(deps: Deps, caller: Caller, { today, lastAsk }: { today: string; lastAsk: Date }) {
  const mine = and(eq(sessions.athleteId, caller.athleteId), isNull(sessions.deletedAt));
  const [[all], [todays], [since]] = await Promise.all([
    deps.db
      .select({ n: count(), first: min(sessions.localDate) })
      .from(sessions)
      .where(and(mine, eq(sessions.status, "completed"))),
    deps.db
      .select({ n: count() })
      .from(sessions)
      .where(and(mine, eq(sessions.localDate, today))),
    deps.db
      .select({ n: count() })
      .from(sessions)
      .where(and(mine, eq(sessions.status, "completed"), gte(sessions.endedAt, lastAsk))),
  ]);
  return {
    workouts: all?.n ?? 0,
    firstTrained: all?.first ?? null,
    startedToday: (todays?.n ?? 0) > 0,
    finishedSinceLastAsk: (since?.n ?? 0) > 0,
  };
}

async function lastAskOf(deps: Deps, caller: Caller): Promise<Date | null> {
  const [row] = await deps.db
    .select({ at: aiConnections.homeCheckedAt })
    .from(aiConnections)
    .where(and(eq(aiConnections.athleteId, caller.athleteId), eq(aiConnections.id, writer(caller))));
  return row?.at ?? null;
}

async function feedbackSince(deps: Deps, caller: Caller, lastAsk: Date): Promise<Output["feedback"]> {
  const rows = await deps.db
    .select({
      id: insightEvents.insightId,
      kind: insightEvents.kind,
      answer: insightEvents.answer,
      at: insightEvents.at,
      headline: insights.headline,
    })
    .from(insightEvents)
    .innerJoin(insights, and(eq(insights.athleteId, insightEvents.athleteId), eq(insights.id, insightEvents.insightId)))
    .where(
      and(
        eq(insightEvents.athleteId, caller.athleteId),
        eq(insightEvents.connectionId, writer(caller)),
        gt(insightEvents.createdAt, lastAsk),
      ),
    );
  return rows
    .filter((row) => row.kind !== "seen")
    .map((row) => ({
      insight_id: row.id,
      headline: row.headline,
      kind: row.kind,
      answer: row.answer,
      at: row.at.toISOString(),
    }));
}

function goalLine(goal: LifterGoal): Output["goals"][number] {
  const { target } = goal;
  const display =
    target.kind === "e1rm"
      ? `${exerciseById(target.exercise_id)?.name ?? target.exercise_id} ${loadText(target.load_lb)}`
      : `Bodyweight ${loadText(target.load_lb)}`;
  return { id: goal.id, target, by: goal.by, status: goal.status, display };
}

function insightLine(insight: Insight, mine: ConnectionID): Output["insights"][number] {
  const { id, author, template, kind, topic, headline, pinned, lifecycle, updated_at } = insight;
  return {
    id,
    author,
    template,
    kind,
    topic,
    headline,
    pinned,
    lifecycle,
    updated_at,
    mine: insight.connection_id === mine,
  };
}

const headlineOf = (due: readonly { cadence: string }[]) =>
  due.length === 0
    ? "Nothing is due on Home. On a scheduled run, end it; if the lifter asked, post only what is new and actionable."
    : `${plural(due.length, "thing")} due on Home: ${due.map((item) => item.cadence.replaceAll("_", " ")).join(", ")}.`;

const CANNOT_POST =
  "This connection can read Home but not post to it. The lifter can turn on Post findings to Home for this AI in Topset under You › AI connections.";

export async function getHomeContext(deps: Deps, caller: Caller): Promise<Output> {
  const now = deps.now();
  const [context, active, { layout, cadences }, lastAsk, live, held, goals] = await Promise.all([
    readContext(deps, caller),
    getActiveProgram(deps, caller),
    cadencesOf(deps, caller),
    lastAskOf(deps, caller),
    liveInsights(deps, caller),
    activeSuppressions(deps, caller),
    listGoals(deps, caller),
  ]);
  const mark = lastAsk ?? new Date(now.getTime() - 24 * 60 * 60_000);
  const [facts, feedback, posted, history] = await Promise.all([
    logFacts(deps, caller, { today: context.today, lastAsk: mark }),
    feedbackSince(deps, caller, mark),
    publishesToday(deps, caller),
    deps.db
      .select({ series: insights.series, updatedAt: insights.updatedAt })
      .from(insights)
      .where(and(eq(insights.athleteId, caller.athleteId), eq(insights.connectionId, writer(caller)))),
  ]);
  const due = dueItems({
    today: context.today,
    cadences,
    plannedDays: (active?.version.days ?? []).flatMap((day) => (day.weekday === null ? [] : [day.weekday])),
    block: blockOf(active),
    ...facts,
    mine: history,
    localDateOf: (at) => localDate(at, context.athlete.tz),
  });
  await deps.db
    .update(aiConnections)
    .set({ homeCheckedAt: now })
    .where(and(eq(aiConnections.athleteId, caller.athleteId), eq(aiConnections.id, writer(caller))));
  const mine = writer(caller);
  const unpinned = live.filter((row) => !row.pinned).length;
  const canPost = hasScope(caller, "home:write");
  const headline = headlineOf(due);
  return {
    ...envelope(context, {
      headline,
      caveats: canPost ? [] : [CANNOT_POST],
    }),
    stage: stageOf(context.athlete.experience, facts.workouts),
    can_post: canPost,
    cadences,
    due,
    widgets: widgetsOf(layout?.items ?? []),
    goals: goals.filter((goal) => goal.status !== "removed").map(goalLine),
    insights: live.map(toInsight).map((insight) => insightLine(insight, mine)),
    feedback,
    suppressions: held,
    limits: {
      stack_slots_left: Math.max(0, STACK_SLOTS - unpinned),
      publishes_left_today: Math.max(0, PUBLISHES_PER_DAY - posted),
      open_question: live.some((row) => row.connectionId === mine && row.question?.answer === null),
    },
  };
}
