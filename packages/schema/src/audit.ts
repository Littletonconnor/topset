// AI connections, the drafts they propose, and the change log every write lands in.
import { z } from "zod";
import { Actor, rowMeta } from "./attribution.ts";
import { ChangeID, ConnectionID, ProgramID, ProposalID, SessionOverrideID, VersionID } from "./ids.ts";
import { IdempotencyKey, Instant, Reason, SlotKey } from "./primitives.ts";
import { ProgramChange, SessionAdjustment } from "./changes.ts";
import { ProgramSpec } from "./program.ts";

export const Scope = z.enum(["training:read", "health:read", "program:propose", "log:write", "notes:write", "home:write"]);

export const AiConnection = z.object({
  id: ConnectionID,
  ...rowMeta,
  client: z.enum(["claude", "chatgpt", "gemini", "cursor", "other"]),
  /** "Claude". Used in every attribution. */
  display_name: z.string().min(1).max(40),
  /** From dynamic client registration. */
  oauth_client_id: z.string().min(1).max(255),
  scopes: z.array(Scope),
  /** Programs always need the lifter; auto-accept covers session tweaks only. */
  auto_accept: z.enum(["off", "session_adjustments"]),
  /** "Save check-ins in Topset": off leaves reports in the chat only. */
  save_reports: z.boolean(),
  /** Off hides readiness, sleep and HRV from this AI even when it was granted health:read. */
  shares_health: z.boolean(),
  last_used_at: Instant.nullable(),
  /** Disconnected. Its history stays attributed. */
  revoked_at: Instant.nullable(),
});

/** The switches the lifter sets on one connection, in Settings › AI connections. Sent whole. */
export const ConnectionPreferences = AiConnection.pick({ auto_accept: true, save_reports: true, shares_health: true });

/** What a review card draws. Server-computed from a proposal's payload. */
export const DiffItem = z.object({
  kind: z.enum([
    "added",
    "removed",
    "swapped",
    "updated",
    "reordered",
    "day_added",
    "day_removed",
    "day_updated",
    "deload_changed",
    "weeks_changed",
    "progression_changed",
    "sets",
    "load",
    "skipped",
  ]),
  /** "Push A · weeks 4–8". */
  where: z.string().min(1).max(80),
  slot_key: SlotKey.nullable(),
  from: z.string().max(140).nullable(),
  to: z.string().max(140).nullable(),
});

export const Diff = z.object({
  /** null for a session adjustment, which writes no version. */
  from_version: z.number().int().min(1).nullable(),
  to_version: z.number().int().min(1).nullable(),
  effective_from_week: z.number().int().min(1).nullable(),
  items: z.array(DiffItem),
  /** "18 other exercises unchanged · this week unchanged". */
  unchanged: z.string().max(140).nullable(),
});

export const ProposalStatus = z.enum([
  "pending",
  "accepted",
  "rejected",
  "superseded",
  "stale",
  "withdrawn",
  "expired",
]);

const proposalFields = {
  id: ProposalID,
  ...rowMeta,
  /** Always an AI connection. */
  author: Actor,
  /** The draft program for new_program. */
  program_id: ProgramID.nullable(),
  /** What a change was written against. Stale once it is no longer current. */
  base_version_id: VersionID.nullable(),
  /** "Swap incline dumbbells for low-incline barbell". */
  title: z.string().min(1).max(80),
  reason: Reason,
  diff: Diff,
  status: ProposalStatus,
  decided_at: Instant.nullable(),
  /** The lifter, or system for auto-accept. */
  decided_by: Actor.nullable(),
  edited_by_user: z.boolean(),
  /** The version accepting created. */
  result_version_id: VersionID.nullable(),
  /** 14 days, or the session date for adjustments. */
  expires_at: Instant,
  /** Unique per connection. */
  idempotency_key: IdempotencyKey,
};

export const NewProgramProposal = z.object({ ...proposalFields, kind: z.literal("new_program"), payload: ProgramSpec });
export const ProgramChangeProposal = z.object({
  ...proposalFields,
  kind: z.literal("program_change"),
  payload: ProgramChange,
});
export const SessionAdjustmentProposal = z.object({
  ...proposalFields,
  kind: z.literal("session_adjustment"),
  payload: SessionAdjustment,
});

/** An AI draft. Nothing reaches the plan until the lifter accepts it. The payload is stored exactly as sent. */
export const Proposal = z.discriminatedUnion("kind", [
  NewProgramProposal,
  ProgramChangeProposal,
  SessionAdjustmentProposal,
]);

/** GET /v1/proposals: which drafts the app lists. */
export const ProposalListQuery = z.object({
  status: z.union([ProposalStatus, z.literal("all")]).default("pending"),
});

/** POST /v1/proposals/:id/reject: the lifter's optional note, shown to the AI that drafted it. */
export const ProposalRejection = z.object({
  note: z.string().min(1).max(280).nullable().default(null),
  /** The id the phone gave the rejection in its own change log, so Undo there names the same change. */
  change_id: ChangeID.optional(),
});

/**
 * POST /v1/proposals/:id/accept: the ids the phone already gave what accepting
 * writes, so the phone and the server name the same version, override and
 * change-log entry. Each is optional; the server makes any left out.
 */
export const ProposalAcceptance = z.object({
  /** The change-log entry for the decision. */
  change_id: ChangeID.optional(),
  /** The version a program change becomes, or the new program's version 1. */
  version_id: VersionID.optional(),
  /** The override an accepted session adjustment becomes. */
  override_id: SessionOverrideID.optional(),
});

/** POST /v1/changes/:id/undo: the id the phone gave the undo in its own change log. */
export const UndoRequest = z.object({ change_id: ChangeID.optional() });

export const ChangeAction = z.enum([
  "program.created",
  "version.created",
  "program.ended",
  "override.added",
  "proposal.created",
  "proposal.decided",
  "session.logged",
  "set.edited",
  "set.deleted",
  "note.added",
  "report.saved",
  "settings.changed",
  "change.reverted",
]);

/** The change log. Append-only: undo writes a new event that points at the one it undid. */
export const ChangeEvent = z.object({
  id: ChangeID,
  ...rowMeta,
  at: Instant,
  actor: Actor,
  action: ChangeAction,
  entity: z.object({ type: z.string().min(1).max(32), id: z.string().min(1).max(64) }),
  /** "Added lateral raises to Push A · you accepted". */
  summary: z.string().min(1).max(120),
  reason: Reason.nullable(),
  /** Version ids for programs; field values for sets and settings. */
  before: z.unknown(),
  after: z.unknown(),
  undoable: z.boolean(),
  revert_of: ChangeID.nullable(),
  reverted_by: ChangeID.nullable(),
});

export type Scope = z.infer<typeof Scope>;
export type AiConnection = z.infer<typeof AiConnection>;
export type ConnectionPreferences = z.infer<typeof ConnectionPreferences>;
export type Diff = z.infer<typeof Diff>;
export type ProposalStatus = z.infer<typeof ProposalStatus>;
export type Proposal = z.infer<typeof Proposal>;
export type ChangeAction = z.infer<typeof ChangeAction>;
export type ChangeEvent = z.infer<typeof ChangeEvent>;
