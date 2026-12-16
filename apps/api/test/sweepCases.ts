// What the tool sweep calls. Every tool the MCP server lists needs an entry
// here, or the sweep fails naming it; endpoints are in sweepRoutes.ts. Setup a
// case needs, such as a draft to withdraw, happens in `prepare` and is not timed.
import type { AthleteID } from "@topset/schema/ids.ts";
import type { Session } from "@topset/schema/log.ts";
import type { Deps } from "../src/services/caller.ts";
import { PROGRAM_SPEC } from "./programSpec.ts";

/** Ids in perf-budgets.json. */
export type BudgetId = "mcp_read" | "mcp_write" | "sync_push";

export interface SweepContext {
  readonly url: string;
  readonly headers: Readonly<Record<string, string>>;
  /** A session the seeded athlete owns, with every set. */
  readonly session: Session;
  readonly deps: Deps;
  readonly athleteId: AthleteID;
  /** Calls an MCP tool as the sweep's connection and returns its structured result, for setup. */
  readonly callTool: (name: string, args: Readonly<Record<string, unknown>>) => Promise<Record<string, unknown>>;
}

export interface ToolCase {
  /** Untimed setup run once before the calls, such as a proposal to withdraw; its result goes to `arguments`. */
  readonly prepare?: (ctx: SweepContext) => Promise<Readonly<Record<string, unknown>>>;
  /** The tool's arguments; the output is parsed with the tool's schema in @topset/schema. */
  readonly arguments: (
    ctx: SweepContext,
    prepared: Readonly<Record<string, unknown>>,
  ) => Readonly<Record<string, unknown>>;
}

// Writes allow 10 a minute per connection and the sweep's clock stands still, so
// each write case keeps one idempotency key: the warm-up call writes, and the timed
// calls are replays of it. Setup writes count too; the sweep makes 13 in all, so
// the sweep moves its clock a minute before each write case.
const once = (tool: string) => ({ reason: "Sweep: every tool answers in shape", idempotency_key: `sweep-${tool}` });

const NOTE = { target: { type: "exercise", id: "back-squat" }, kind: "note", body: "Brace before the descent." };

/** A field of a setup result, which must be there. */
function field(value: Readonly<Record<string, unknown>>, ...path: readonly string[]): unknown {
  const found = path.reduce<unknown>(
    (at, key) => (typeof at === "object" && at !== null ? (at as Record<string, unknown>)[key] : undefined),
    value,
  );
  if (found === undefined) {
    throw new Error(`Sweep setup returned no ${path.join(".")}: ${JSON.stringify(value)}`);
  }
  return found;
}

/** One entry per MCP tool, added with the tool. */
export const TOOL_CASES: Readonly<Record<string, ToolCase>> = {
  get_athlete: { arguments: () => ({}) },
  get_training_summary: { arguments: () => ({ period: "this_block", series: true }) },
  get_sessions: { arguments: () => ({ period: "last_28_days", detail: "sets" }) },
  get_exercise_progress: { arguments: () => ({ exercise_id: "back-squat", weeks: 12 }) },
  get_readiness: { arguments: () => ({ days: 14 }) },
  get_program: { arguments: () => ({}) },
  search_exercises: { arguments: () => ({ query: "squat" }) },
  list_changes: { arguments: () => ({}) },
  list_reports: { arguments: () => ({}) },
  validate_program: { arguments: () => ({ program: PROGRAM_SPEC }) },
  propose_program: { arguments: () => ({ program: PROGRAM_SPEC, ...once("propose_program") }) },
  propose_program_change: {
    prepare: async (ctx) => ctx.callTool("get_program", {}),
    arguments: (_, found) => ({
      program_id: field(found, "program", "id"),
      base_version: field(found, "program", "version"),
      title: "Dumbbell bench for a shoulder",
      changes: [{ op: "swap_exercise", slot_key: "upper-a.1", exercise_id: "dumbbell-bench-press" }],
      ...once("propose_program_change"),
    }),
  },
  // An off day: the whole session lighter, as "zero sleep, keep it light" asks.
  propose_session_adjustment: {
    arguments: () => ({
      date: "2026-12-15",
      changes: [
        { op: "scale_load", pct: -10 },
        { op: "change_sets", delta: -1 },
      ],
      ...once("propose_session_adjustment"),
    }),
  },
  log_session: {
    arguments: () => ({
      date: "2026-12-12",
      name: "Hotel gym",
      exercises: [{ exercise_id: "goblet-squat", sets: [{ load_lb: 70, reps: 12, rpe: 8 }] }],
      ...once("log_session"),
    }),
  },
  add_note: { arguments: () => ({ ...NOTE, ...once("add_note") }) },
  save_report: {
    arguments: () => ({
      kind: "weekly",
      period: "last_week",
      headline: "Week 2 done in full, every lift up",
      lifts: [{ exercise_id: "back-squat", comment: "Moved up again at the same effort." }],
      next: "Same plan this week; add a set to rows if they feel easy.",
      ...once("save_report"),
    }),
  },
  // Withdrawing twice is harmless, so every call withdraws the same draft.
  withdraw_proposal: {
    prepare: async (ctx) =>
      ctx.callTool("propose_session_adjustment", {
        date: "2026-12-18",
        changes: [{ op: "scale_load", pct: -5 }],
        ...once("withdraw_proposal.setup"),
      }),
    arguments: (_, proposed) => ({
      proposal_id: field(proposed, "proposal", "id"),
      reason: "Changed my mind about this",
    }),
  },
  revert_change: {
    prepare: async (ctx) =>
      ctx.callTool("add_note", { ...NOTE, body: "Sweep: a note to revert.", ...once("revert_change.setup") }),
    arguments: (_, note) => ({ change_id: field(note, "change_id"), ...once("revert_change") }),
  },
  list_feedback: { arguments: () => ({}) },
  get_home_context: { arguments: () => ({}) },
  publish_insight: {
    arguments: () => ({
      template: "trend",
      topic: { kind: "exercise", id: "back-squat" },
      lifecycle: { kind: "persistent" },
      headline: "Squat keeps climbing this block",
      figures: [{ metric: "e1rm", exercise_id: "back-squat", period: "this_block" }],
      action: { kind: "open_exercise", exercise_id: "back-squat" },
      ...once("publish_insight"),
    }),
  },
  // Nothing current in the series, so the update starts it.
  update_insight: {
    arguments: () => ({
      series: "weekly_check_in",
      headline: "Last week went to plan",
      figures: [{ metric: "sessions", period: "last_week" }],
      ...once("update_insight"),
    }),
  },
  resolve_insight: {
    prepare: async (ctx) =>
      ctx.callTool("publish_insight", {
        template: "observation",
        topic: { kind: "consistency", id: "sweep" },
        lifecycle: { kind: "persistent" },
        headline: "You train most often early in the week",
        ...once("resolve_insight.setup"),
      }),
    arguments: (_, posted) => ({ insight_id: field(posted, "insight_id"), ...once("resolve_insight") }),
  },
  get_body: { arguments: () => ({ weeks: 12 }) },
  add_exercise: {
    arguments: () => ({
      name: "Sweep row",
      movement_pattern: "horizontal_pull",
      primary_muscles: ["lats"],
      equipment: ["cable"],
      loading_type: "cable",
      mechanic: "compound",
      laterality: "bilateral",
      ...once("add_exercise"),
    }),
  },
  // pnpm new:tool adds a case above this line.
};
