// The parts of an insight Topset fills in: the figures it resolves from its
// own numbers, and the one action row at the bottom of the card, whose label
// Topset writes so every insight's button reads the same way.
import { z } from "zod";
import { ExerciseID, ProposalID, ReportID } from "./ids.ts";
import { TrackableGoal } from "./lifterGoal.ts";
import { LocalDate } from "./primitives.ts";

/** A number Topset already computes. sleep and hrv need health:read. */
export const FigureMetric = z.enum(["e1rm", "hard_sets", "sessions", "records", "sleep", "hrv"]);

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

export type FigureMetric = z.infer<typeof FigureMetric>;
export type InsightFigure = z.infer<typeof InsightFigure>;
export type InsightAction = z.infer<typeof InsightAction>;
