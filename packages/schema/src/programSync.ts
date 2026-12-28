// Programs between the phone and the API. The phone builds, edits and undoes
// programs offline, so it names every version, override and change-log entry
// itself and sends what the server has not seen yet; the server stores them
// under those ids, so Undo on either side names the same change.
import { z } from "zod";
import { ChangeAction } from "./audit.ts";
import { ChangeID, ProgramID, SessionOverrideID, VersionID } from "./ids.ts";
import { Instant, LocalDate } from "./primitives.ts";
import { Program, ProgramVersion } from "./program.ts";
import { ProgramPhase } from "./programPhase.ts";
import { ProgramResumes } from "./programResume.ts";
import { SessionOverride, SessionOverrideUpload } from "./sessionOverride.ts";

/** A version as the phone sends it. The server stores it once and never changes it. */
export const ProgramVersionUpload = ProgramVersion.pick({
  id: true,
  number: true,
  parent_version_id: true,
  weeks: true,
  deload: true,
  ramp: true,
  schedule: true,
  progression: true,
  effective_from_week: true,
  reason: true,
  proposal_id: true,
  edited_by_user: true,
  days: true,
  created_at: true,
});

/** The change-log actions the lifter makes to a program on the phone. */
export const ProgramChangeAction = ChangeAction.extract([
  "program.created",
  "version.created",
  "program.ended",
  "override.added",
  "change.reverted",
]);

/** One line of the phone's change log about this program, under the phone's id. */
export const ProgramChangeRecord = z.object({
  id: ChangeID,
  at: Instant,
  action: ProgramChangeAction,
  /** "Added lateral raises to Push A". */
  summary: z.string().min(1).max(120),
  /** The version live before and the one this change made, for program.created and version.created. */
  before_version_id: VersionID.nullable(),
  after_version_id: VersionID.nullable(),
  /** The override this change added, for override.added. */
  override_id: SessionOverrideID.nullable(),
  /** The change this one undid, for change.reverted. */
  revert_of: ChangeID.nullable(),
});

/**
 * PUT /v1/programs/:id: the program as it stands on the phone, with the
 * versions, overrides and change-log lines the server may not have yet.
 * Idempotent: anything already stored under its id is skipped, except an
 * override, which is replaced so an undone one arrives deleted.
 */
export const ProgramUpload = z.object({
  id: ProgramID,
  name: Program.shape.name,
  goal: Program.shape.goal,
  /** Drafts exist only on the server, while an AI's new program waits. */
  status: z.enum(["active", "inactive", "ended"]),
  started_on: LocalDate,
  ended_on: LocalDate.nullable(),
  /** Each time it picked up again after a stop, oldest first; left out by phones from before stopping. */
  resumes: ProgramResumes.default([]),
  /** Which phase of a longer program this is; left out by phones from before phases, which leaves it as stored. */
  phase: ProgramPhase.nullable().optional(),
  origin: Program.shape.origin,
  versions: z.array(ProgramVersionUpload).max(100),
  overrides: z.array(SessionOverrideUpload).max(100),
  changes: z.array(ProgramChangeRecord).max(100),
});

/** GET /v1/programs: one program with every version and override, for a phone restoring or catching up. */
export const ProgramRecord = z.object({
  program: Program,
  /** Oldest first. */
  versions: z.array(ProgramVersion).min(1),
  /** Deleted ones included, so a phone learns of an undo. */
  overrides: z.array(SessionOverride),
});

export type ProgramVersionUpload = z.infer<typeof ProgramVersionUpload>;
export type ProgramChangeRecord = z.infer<typeof ProgramChangeRecord>;
export type ProgramUpload = z.infer<typeof ProgramUpload>;
export type ProgramRecord = z.infer<typeof ProgramRecord>;
