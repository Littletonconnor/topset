// One planned session changed for one week only: the lifter's "This week
// only" in the app, or an accepted session adjustment from an AI. It writes no
// program version, and next targets are unaffected.
import { z } from "zod";
import { rowMeta } from "./attribution.ts";
import { AdjustOp } from "./changes.ts";
import { ProgramID, ProposalID, SessionOverrideID } from "./ids.ts";
import { DayKey } from "./primitives.ts";

export const SessionOverride = z.object({
  id: SessionOverrideID,
  ...rowMeta,
  program_id: ProgramID,
  /** The program week it applies to: 1 is the week of started_on. */
  week: z.number().int().min(1).max(26),
  day_key: DayKey,
  /** Applied in order when that session starts. */
  changes: z.array(AdjustOp).min(1).max(10),
  /** The accepted session adjustment it came from; null for the lifter's own. */
  proposal_id: ProposalID.nullable(),
});

/** An override as the phone sends it. Undo sends it again with deleted_at set. */
export const SessionOverrideUpload = SessionOverride.pick({
  id: true,
  week: true,
  day_key: true,
  changes: true,
  proposal_id: true,
  created_at: true,
  deleted_at: true,
});

export type SessionOverride = z.infer<typeof SessionOverride>;
export type SessionOverrideUpload = z.infer<typeof SessionOverrideUpload>;
