// What the report draws: the part of save_report's structured result that the
// MCP App reads. packages/schema promises only that `figures` is a JSON object
// and leaves its shape to this template; this file is that shape. The server
// builds it (Topset does the numbers), and the app parses it before drawing.
//
// zod/mini, not zod: this file ships inside the HTML, and the mini build keeps
// the bundle small. Its schemas still infer the same types.
import * as z from "zod/mini";

const LocalDate = z.string().check(z.regex(/^\d{4}-\d{2}-\d{2}$/));
const Lb = z.number().check(z.gte(0));
const Count = z.number().check(z.gte(0));

/** One stat tile: "57 of 58 · 98%". Every string is house notation from the server. */
export const Tile = z.object({
  label: z.string(),
  value: z.string(),
  /** Smaller text after the value: "of 58", "lb" or "kg". */
  suffix: z.nullable(z.string()),
  /** The line under it: "98%", "+3% vs wk 1". */
  detail: z.nullable(z.string()),
});

/** e1RM change across a block, for the strength chart. */
export const LiftBlock = z.object({
  start_lb: Lb,
  end_lb: Lb,
  change_lb: z.number(),
  /** Week the lift first appears, 1 if it ran all block. */
  from_week: z.int().check(z.gte(1)),
  /** Last week it was trained. */
  to_week: z.int().check(z.gte(1)),
});

export const Lift = z.object({
  exercise: z.object({ id: z.string(), name: z.string() }),
  flag: z.nullable(z.enum(["pr", "stall"])),
  /** "310 × 5 @ 8", the period's best set. */
  top_set: z.nullable(z.string()),
  e1rm_lb: z.nullable(Lb),
  /** Against the week before the reported one. */
  change_lb: z.nullable(z.number()),
  /** Oldest first, one entry per week; null for a week without the lift. */
  e1rm_by_week: z.array(z.object({ week_of: LocalDate, e1rm_lb: z.nullable(Lb) })),
  /** Sessions with the lift in the window. Under 3 draws dots without a line. */
  exposures: z.int().check(z.gte(0)),
  /** Block reports only. */
  block: z.nullable(LiftBlock),
});

export const VolumeGroup = z.object({
  label: z.string(),
  /** Hard sets; secondary muscles count half, so halves are allowed. */
  sets: Count,
  target_min: Count,
  target_max: Count,
  /** The comparison period's sets, drawn as a tick. */
  prior: z.nullable(Count),
  /** Always shown as a word, never by colour alone. */
  flag: z.nullable(z.enum(["under", "low", "over"])),
});

export const Volume = z.object({
  /** "week 1", "prior week". Names the tick. */
  compare_label: z.nullable(z.string()),
  /** Block reports draw the weekly average. */
  per_week: z.boolean(),
  groups: z.array(VolumeGroup),
});

export const ReadinessBand = z.enum(["green", "yellow", "red"]);

/** Null when the AI has no health:read or there are under 14 days of data; a caveat says which. */
export const Recovery = z.object({
  days: z.array(z.object({ date: LocalDate, band: z.nullable(ReadinessBand) })),
});

export const Week = z.object({
  week: z.int().check(z.gte(1)),
  sessions_done: z.int().check(z.gte(0)),
  sessions_planned: z.int().check(z.gte(0)),
  sets_done: z.int().check(z.gte(0)),
  sets_planned: z.int().check(z.gte(0)),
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
  units: z.optional(z.enum(["lb", "kg"])),
  program: z.string(),
  /** The AI that wrote the words: "Claude". */
  author: z.string(),
  tiles: z.array(Tile).check(z.maxLength(4)),
  lifts: z.array(Lift).check(z.maxLength(6)),
  volume: z.nullable(Volume),
  recovery: z.nullable(Recovery),
  /** Block reports only: one row per week of the block. */
  weeks: z.nullable(z.array(Week)),
  proposal: z.nullable(ProposalCard),
  caveats: z.array(z.string()),
});

/** The fields of save_report's structured result that the app reads. */
export const ReportView = z.object({
  status: z.enum(["saved", "shown"]),
  report: z.object({
    id: z.string(),
    kind: z.enum(["weekly", "block"]),
    /** "Week 2 of 8", "Block review". */
    title: z.string(),
    period: z.object({ from: LocalDate, to: LocalDate }),
  }),
  figures: ReportFigures,
  /** https://mcp.gettopset.app/open/reports/<id>; null when the report was only shown. */
  app_link: z.nullable(z.string()),
});

export type Tile = z.infer<typeof Tile>;
export type Lift = z.infer<typeof Lift>;
export type VolumeGroup = z.infer<typeof VolumeGroup>;
export type Volume = z.infer<typeof Volume>;
export type ReadinessBand = z.infer<typeof ReadinessBand>;
export type Recovery = z.infer<typeof Recovery>;
export type Week = z.infer<typeof Week>;
export type ProposalCard = z.infer<typeof ProposalCard>;
export type ReportFigures = z.infer<typeof ReportFigures>;
export type ReportView = z.infer<typeof ReportView>;
