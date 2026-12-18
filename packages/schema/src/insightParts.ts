// The parts of an insight Topset fills in: the figures it resolves from its
// own numbers, and the one action row at the bottom of the card, whose label
// Topset writes so every insight's button reads the same way.
import { z } from "zod";
import { ExerciseID, ProposalID, ReportID } from "./ids.ts";
import { TrackableGoal } from "./lifterGoal.ts";
import { LocalDate } from "./primitives.ts";
import { MuscleGroup } from "./vocab.ts";

/** A number Topset already computes. sleep and hrv need health:read. */
export const FigureMetric = z.enum(["e1rm", "hard_sets", "sessions", "records", "sleep", "hrv"]);

export const FigurePeriod = z.enum(["this_week", "last_week", "last_28_days", "this_block", "last_block"]);

/** What the AI sends: which number, about what, over which period. Topset fills in the value. */
export const FigureRef = z
  .strictObject({
    metric: FigureMetric,
    exercise_id: ExerciseID.optional().describe("For e1rm: the lift."),
    muscle_group: MuscleGroup.optional().describe("For hard_sets: the group. Leave out for every group together."),
    period: FigurePeriod.default("this_week"),
    compare: z
      .enum(["prior_period", "none"])
      .default("prior_period")
      .describe("Also resolve the same length just before, for a change."),
  })
  .refine((ref) => ref.metric !== "e1rm" || ref.exercise_id !== undefined, {
    message: "e1rm needs exercise_id",
    path: ["exercise_id"],
  });

const Point = z.object({ date: LocalDate, value: z.number() });

/** One resolved, frozen figure, drawn by the template. */
export const InsightFigure = z.object({
  metric: FigureMetric,
  /** "Est. max · Squat", "Hard sets · Back". */
  label: z.string().min(1).max(60),
  period: z.object({ label: z.string(), from: LocalDate, to: LocalDate }),
  value: z.number().nullable(),
  /** "282 lb", "9 sets", "7h 40m". */
  display: z.string().min(1).max(40),
  /** The same length just before, when compared. */
  prior: z.object({ value: z.number().nullable(), display: z.string().max(40) }).nullable(),
  /** A line under the number: "Top set 245 × 6 @ 8". */
  detail: z.string().max(60).nullable(),
  /** "+18 lb", "−5 sets"; null without a comparison. */
  change_display: z.string().max(40).nullable(),
  /** Oldest first, for a line or bars; empty when the template draws none. */
  series: z.array(Point).max(16),
});

export const InsightActionKind = z.enum([
  "review_proposal",
  "open_exercise",
  "track_goal",
  "read_report",
  "open_history",
  "ask_ai",
]);

/** What the AI asks for. Recommendation needs review_proposal with its own pending proposal. */
export const InsightActionInput = z.strictObject({
  kind: InsightActionKind,
  proposal_id: ProposalID.optional().describe(
    "review_proposal: your pending proposal, or the accepted one to keep or undo.",
  ),
  exercise_id: ExerciseID.optional().describe("open_exercise: the lift to open."),
  report_id: ReportID.optional().describe("read_report: a report you saved."),
  goal: TrackableGoal.optional().describe("track_goal: the target the lifter can tap to track."),
});

/** The action row as stored: Topset's label, and what the tap opens. */
export const InsightAction = z.object({
  kind: InsightActionKind,
  /** "Review change", "Open Squat", "Ask Claude why". Written by Topset. */
  label: z.string().min(1).max(32),
  /** "Waiting for you" beside a pending proposal. */
  aside: z.string().max(24).nullable(),
  proposal_id: ProposalID.nullable(),
  exercise_id: ExerciseID.nullable(),
  report_id: ReportID.nullable(),
  goal: TrackableGoal.nullable(),
});

export type FigureRef = z.infer<typeof FigureRef>;
export type FigureMetric = z.infer<typeof FigureMetric>;
export type InsightFigure = z.infer<typeof InsightFigure>;
export type InsightActionInput = z.infer<typeof InsightActionInput>;
export type InsightAction = z.infer<typeof InsightAction>;
