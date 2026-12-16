// The shape of save_report's `figures`. packages/schema promises only that
// `figures` is a JSON object; this file is its shape. The server builds it
// (Topset does the numbers), freezes it on the report, and the phone reads it.
import { z } from "zod";

const LocalDate = z.string().regex(/^\d{4}-\d{2}-\d{2}$/);
const Lb = z.number().gte(0);
const Count = z.number().gte(0);

/** One stat tile: "57 of 58 · 98%". Every string is house notation from the server. */
export const Tile = z.object({
  label: z.string(),
  value: z.string(),
  /** Smaller text after the value: "of 58", "lb" or "kg". */
  suffix: z.string().nullable(),
  /** The line under it: "98%", "+3% vs wk 1". */
  detail: z.string().nullable(),
});

/** e1RM change across a block. */
export const LiftBlock = z.object({
  start_lb: Lb,
  end_lb: Lb,
  change_lb: z.number(),
  /** Week the lift first appears, 1 if it ran all block. */
  from_week: z.int().gte(1),
  /** Last week it was trained. */
  to_week: z.int().gte(1),
});

export const Lift = z.object({
  exercise: z.object({ id: z.string(), name: z.string() }),
  flag: z.enum(["pr", "stall"]).nullable(),
  /** "310 × 5 @ 8", the period's best set. */
  top_set: z.string().nullable(),
  e1rm_lb: Lb.nullable(),
  /** Against the week before the reported one. */
  change_lb: z.number().nullable(),
  /** Oldest first, one entry per week; null for a week without the lift. */
  e1rm_by_week: z.array(z.object({ week_of: LocalDate, e1rm_lb: Lb.nullable() })),
  /** Sessions with the lift in the window. */
  exposures: z.int().gte(0),
  /** Block reports only. */
  block: LiftBlock.nullable(),
});

export const VolumeGroup = z.object({
  label: z.string(),
  /** Hard sets; secondary muscles count half, so halves are allowed. */
  sets: Count,
  target_min: Count,
  target_max: Count,
  /** The comparison period's sets. */
  prior: Count.nullable(),
  flag: z.enum(["under", "low", "over"]).nullable(),
});

export const Volume = z.object({
  /** "week 1", "prior week": what the prior sets compare against. */
  compare_label: z.string().nullable(),
  /** Block reports give the weekly average. */
  per_week: z.boolean(),
  groups: z.array(VolumeGroup),
});

export const ReadinessBand = z.enum(["green", "yellow", "red"]);

/** Null when the AI has no health:read or there are under 14 days of data; a caveat says which. */
export const Recovery = z.object({
  days: z.array(z.object({ date: LocalDate, band: ReadinessBand.nullable() })),
});

export const Week = z.object({
  week: z.int().gte(1),
  sessions_done: z.int().gte(0),
  sessions_planned: z.int().gte(0),
  sets_done: z.int().gte(0),
  sets_planned: z.int().gte(0),
  deload: z.boolean(),
  /** Names of planned days that were not done. */
  missed: z.array(z.string()),
});

export const ProposalCard = z.object({
  id: z.string(),
  title: z.string(),
  /** "Proposed change · version 4 → 5 · waiting for Connor". */
  context: z.string(),
  status: z.enum(["pending", "accepted", "rejected", "withdrawn", "superseded"]),
});

export const ReportFigures = z.object({
  /** How the lifter reads loads; every `_lb` field stays pounds. Reports saved before units existed have none: pounds. */
  units: z.enum(["lb", "kg"]).optional(),
  program: z.string(),
  /** The AI that wrote the words: "Claude". */
  author: z.string(),
  tiles: z.array(Tile).max(4),
  lifts: z.array(Lift).max(6),
  volume: Volume.nullable(),
  recovery: Recovery.nullable(),
  /** Block reports only: one row per week of the block. */
  weeks: z.array(Week).nullable(),
  proposal: ProposalCard.nullable(),
  caveats: z.array(z.string()),
});

export type Tile = z.infer<typeof Tile>;
export type Lift = z.infer<typeof Lift>;
export type Volume = z.infer<typeof Volume>;
export type Recovery = z.infer<typeof Recovery>;
export type Week = z.infer<typeof Week>;
export type ProposalCard = z.infer<typeof ProposalCard>;
export type ReportFigures = z.infer<typeof ReportFigures>;
