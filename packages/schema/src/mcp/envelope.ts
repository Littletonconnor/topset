// Shapes every MCP tool shares: periods, references, the read envelope, the
// write inputs and results, and errors.
import { z } from "zod";
import { ChangeID, ExerciseID, ProposalID } from "../ids.ts";
import { IdempotencyKey, Instant, LbDelta, LocalDate, Reason, Rpe, TimeZone } from "../primitives.ts";

/** Tools that take a window accept one shape, so models don't do date math. "Block" is the current program. */
export const Period = z
  .union([
    z.enum(["this_week", "last_week", "last_7_days", "last_28_days", "this_block", "last_block"]),
    z.strictObject({
      from: LocalDate.describe("First day, YYYY-MM-DD, in the lifter's time zone."),
      to: LocalDate.describe("Last day, inclusive."),
    }),
  ])
  .describe(
    "A named window or {from, to} local dates, in the lifter's time zone. Inside a program a week runs 7 days from the program's first day; outside one, Monday to Sunday. \"block\" is the current program from its start.",
  );

export const CompareTo = z
  .enum(["prior_period", "plan", "block_start", "none"])
  .describe(
    "What changes are measured against: the same length just before, the plan only, the program's first week, or nothing.",
  );

/** An opaque page token from a previous call's next_cursor. */
export const Cursor = z
  .string()
  .min(1)
  .max(200)
  .describe("next_cursor from the previous page. Leave out for the first page.");

/** Names travel with ids, never a bare id. */
export const ExerciseRef = z.object({ id: ExerciseID, name: z.string().min(1) });

export const DateSpan = z.object({ label: z.string().min(1), from: LocalDate, to: LocalDate });

/** A set as tools report it; display is house notation so models quote rather than format. */
export const SetLine = z.object({
  load_lb: z.number().nullable(),
  reps: z.number().int().nullable(),
  rpe: Rpe.nullable(),
  /** "315 × 5 @ 8". */
  display: z.string(),
});

/** A change always names what it is measured against. */
export const E1rmChange = z.object({
  value_lb: z.number(),
  change_lb: LbDelta.nullable(),
  vs: z.enum(["previous best", "prior week", "block start", "prior period"]).nullable(),
  display: z.string(),
});

export const PrKind = z.enum(["e1rm", "load", "rep", "volume"]);

/**
 * Fields on every read result. Keys are never dropped: null means not logged.
 * Dates are local to the athlete's tz.
 */
export const readEnvelope = {
  as_of: Instant,
  tz: TimeZone,
  /** One line with the number first. */
  headline: z.string().min(1),
  /** Limits the model must repeat, such as missing RPE. */
  caveats: z.array(z.string()),
  next_cursor: z.string().nullable(),
};

/** Every write takes these, except withdraw_proposal (withdrawing twice is harmless). */
export const writeInput = {
  reason: Reason.describe(
    "Why, in one plain sentence to the lifter, 8–140 characters. They read it on the card and in the change log.",
  ),
  idempotency_key: IdempotencyKey.describe(
    'Any string unique to this write, such as "swap-row-2026-12-15". Sending the same key again returns the first result and writes nothing, so a retry never doubles it.',
  ),
};

export const WriteStatus = z.enum([
  "pending",
  "accepted",
  "logged",
  "saved",
  "shown",
  "withdrawn",
  "reverted",
  "resolved",
]);

export const ProposalRef = z.object({
  id: ProposalID,
  kind: z.enum(["new_program", "program_change", "session_adjustment"]),
  title: z.string(),
});

export const writeResult = {
  status: WriteStatus,
  change_id: ChangeID.nullable(),
  /** https://mcp.gettopset.app/open/… link that opens the app on this screen. */
  app_link: z.string().nullable(),
  message: z.string(),
  warnings: z.array(z.string()),
};

export const ErrorCode = z.enum([
  "invalid_input",
  "unknown_exercise",
  "unknown_lift",
  "not_found",
  "stale_base_version",
  "period_open",
  "lint_failed",
  "scope_missing",
  "not_owner",
  "not_allowed",
  "rate_limited",
  "unsupported_number",
  "stack_full",
  "suppressed",
]);

/** Returned with isError: true, so the model can read it and fix the call. */
export const ToolError = z.object({
  error: z.object({
    code: ErrorCode,
    message: z.string().min(1),
    /** What to do next. */
    fix: z.string().min(1),
    details: z.record(z.string(), z.unknown()).nullable(),
  }),
});

export type Period = z.infer<typeof Period>;
export type ToolError = z.infer<typeof ToolError>;
