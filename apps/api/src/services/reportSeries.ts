// Saving a weekly report also updates the author's weekly check-in on Home
//, so the existing weekly prompt needs no new call. It
// follows publish_insight's rules: only with home:write and an unblocked
// series, and a skipped update never fails the report.
import { and, eq } from "drizzle-orm";
import { InsightID } from "@topset/schema/ids.ts";
import type { InsightFigure } from "@topset/schema/insightParts.ts";
import type { ReportID } from "@topset/schema/ids.ts";
import { insights } from "../db/home.ts";
import type { Caller, Deps } from "./caller.ts";
import { hasScope, writer } from "./caller.ts";
import { isFailure } from "./failures.ts";
import { newId } from "./ids.ts";
import { resolveFigures } from "./insightFigures.ts";
import { activeSuppressions, blockedBy } from "./insightRows.ts";
import type { Write } from "./writes.ts";

const HEADLINE_MAX = 80;

/** The report's headline cut at a word to fit a card. */
export function cardHeadline(text: string): string {
  if (text.length <= HEADLINE_MAX) {
    return text;
  }
  const cut = text.slice(0, HEADLINE_MAX - 1);
  return `${cut.slice(0, Math.max(cut.lastIndexOf(" "), 40))}…`;
}

/** The figures for the check-in card, or null when Home shouldn't be updated. */
export async function checkInFigures(
  deps: Deps,
  caller: Caller,
  kind: "weekly" | "block",
): Promise<InsightFigure[] | null> {
  if (kind !== "weekly" || !hasScope(caller, "home:write")) {
    return null;
  }
  const blocked = blockedBy(await activeSuppressions(deps, caller), {
    template: "check_in",
    topic: { kind: "week", id: "weekly_check_in" },
    series: "weekly_check_in",
  });
  if (blocked !== null) {
    return null;
  }
  const figures = await resolveFigures(deps, caller, [
    { metric: "sessions", period: "last_week", compare: "none" },
    { metric: "hard_sets", period: "last_week", compare: "prior_period" },
  ]);
  return isFailure(figures) ? null : figures;
}

/** Replaces this connection's current weekly check-in with one linking the report. */
export async function updateCheckIn(
  write: Write,
  card: { readonly reportId: ReportID; readonly headline: string; readonly figures: InsightFigure[] },
): Promise<void> {
  const { tx, caller, now } = write;
  await tx
    .update(insights)
    .set({ status: "replaced", updatedAt: now, updatedBy: caller.actor })
    .where(
      and(
        eq(insights.athleteId, caller.athleteId),
        eq(insights.connectionId, writer(caller)),
        eq(insights.series, "weekly_check_in"),
        eq(insights.status, "active"),
      ),
    );
  await tx.insert(insights).values({
    id: newId("ins", InsightID),
    athleteId: caller.athleteId,
    createdAt: now,
    createdBy: caller.actor,
    updatedAt: now,
    updatedBy: caller.actor,
    connectionId: writer(caller),
    author: caller.actor.name,
    template: "check_in",
    topic: { kind: "week", id: "weekly_check_in" },
    lifecycle: { kind: "recurring", series: "weekly_check_in" },
    series: "weekly_check_in",
    headline: cardHeadline(card.headline),
    body: null,
    figures: card.figures,
    action: {
      kind: "read_report",
      label: "Read check-in",
      aside: null,
      proposal_id: null,
      exercise_id: null,
      report_id: card.reportId,
      goal: null,
    },
    question: null,
    status: "active",
  });
}
