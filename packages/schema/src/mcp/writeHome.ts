// Home's four tools: get_home_context, then publish_insight, update_insight
// and resolve_insight. The AI writes words and names figures; Topset decides
// what is due, resolves every number and enforces the lifter's dismissals.
import { z } from "zod";
import { InsightID, LifterGoalID } from "../ids.ts";
import { Cadence, LifterStage, WidgetSize, WidgetType } from "../home.ts";
import {
  Insight,
  InsightEventKind,
  InsightKind,
  InsightSeries,
  InsightTemplate,
  InsightTopic,
  Lifecycle,
  Suppression,
} from "../insight.ts";
import { FigureRef, InsightActionInput, InsightFigure } from "../insightParts.ts";
import { GoalTarget } from "../lifterGoal.ts";
import { Instant, LocalDate } from "../primitives.ts";
import { ExerciseRef, readEnvelope, writeInput, writeResult } from "./envelope.ts";

export const GetHomeContextInput = z.strictObject({});

export const DueItem = z.object({
  cadence: Cadence,
  /** The series an update for this cadence belongs to. */
  series: InsightSeries,
  /** "Last week ended Sunday and has no check-in." */
  why: z.string(),
});

export const GetHomeContextOutput = z.object({
  ...readEnvelope,
  stage: LifterStage.describe(
    "How much the lifter has logged in Topset (beginner until 12 workouts), which sets what to stress on Home. Not their experience: get_athlete has that.",
  ),
  /** false without home:write: this connection can read Home but not post to it. */
  can_post: z.boolean(),
  cadences: z.array(Cadence),
  /** Empty: nothing is due, so end the run. */
  due: z.array(DueItem),
  /** What the lifter keeps on Home, in order. */
  widgets: z.array(
    z.object({
      type: WidgetType,
      size: WidgetSize,
      exercise: ExerciseRef.nullable().describe("Deprecated: the first of exercises, or null. Read exercises."),
      exercises: z
        .array(ExerciseRef)
        .describe("Strength's lifts, as the lifter chose them. Empty: their three most-trained lifts."),
    }),
  ),
  goals: z.array(
    z.object({
      id: LifterGoalID,
      target: GoalTarget,
      by: LocalDate.nullable(),
      status: z.string(),
      display: z.string(),
    }),
  ),
  /** Active and pinned insights from every AI; mine marks this connection's. */
  insights: z.array(
    Insight.pick({
      id: true,
      author: true,
      template: true,
      kind: true,
      topic: true,
      headline: true,
      pinned: true,
    }).extend({ mine: z.boolean(), lifecycle: Lifecycle, updated_at: Instant }),
  ),
  /** What the lifter did to this connection's insights since it last asked. */
  feedback: z.array(
    z.object({
      insight_id: InsightID,
      headline: z.string(),
      kind: InsightEventKind,
      answer: z.string().nullable(),
      at: Instant,
    }),
  ),
  suppressions: z.array(Suppression),
  limits: z.object({
    /** Of three active, unpinned insights across every AI. */
    stack_slots_left: z.number().int().min(0),
    publishes_left_today: z.number().int().min(0),
    /** This connection already has a Question waiting. */
    open_question: z.boolean(),
  }),
});

const InsightWords = {
  headline: z
    .string()
    .trim()
    .min(8)
    .max(60)
    .describe(
      "One short sentence, one idea, number first where there is one: it is a single row on Home, two lines at most. Every number must be in the figures.",
    ),
  body: z
    .string()
    .trim()
    .min(1)
    .max(280)
    .optional()
    .describe("The why, two sentences at most, shown when the lifter taps the finding."),
  figures: z
    .array(FigureRef)
    .max(3)
    .default([])
    .describe("Numbers Topset resolves and draws. Quote only these in the words."),
};

export const PublishInsightInput = z.strictObject({
  template: InsightTemplate.describe(
    "attention for a heads-up, milestone for a win, recommendation with your pending proposal, question to ask; topset://insight-templates has each.",
  ),
  topic: InsightTopic.describe(
    'What it is about, such as { kind: "exercise", id: "deadlift" } or { kind: "muscle_group", id: "chest" }. Dismissing blocks the topic.',
  ),
  lifecycle: Lifecycle.describe(
    "temporary with ends_on (at most 7 days away), recurring with a series, or persistent until resolved.",
  ),
  ...InsightWords,
  action: InsightActionInput.optional().describe("The one action row. Leave out for a question."),
  answers: z
    .array(z.string().trim().min(1).max(24))
    .min(2)
    .max(4)
    .optional()
    .describe("question only: 2 to 4 short answers the lifter taps."),
  ...writeInput,
});

export const InsightWriteOutput = z.object({
  ...writeResult,
  insight_id: InsightID,
  kind: InsightKind,
  figures: z.array(InsightFigure),
});

export const UpdateInsightInput = z
  .strictObject({
    insight_id: InsightID.optional().describe("The insight to replace. Or name a series."),
    series: InsightSeries.optional().describe("Replace your current insight in this series, or start it."),
    ...InsightWords,
    action: InsightActionInput.optional().describe("The one action row. Left out, the insight keeps its action."),
    ...writeInput,
  })
  .refine((input) => (input.insight_id === undefined) !== (input.series === undefined), {
    message: "Send insight_id or series, not both.",
    path: ["insight_id"],
  });

export const ResolveInsightInput = z.strictObject({
  insight_id: InsightID.describe("Your insight's id, from publish_insight or get_home_context."),
  /** The reason is the outcome: why it ended, in one line the lifter may read. */
  ...writeInput,
});

export const ResolveInsightOutput = z.object({ ...writeResult, insight_id: InsightID });
