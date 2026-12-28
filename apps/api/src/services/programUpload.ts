// PUT /v1/programs/:id: a program from the phone, which builds, edits and
// undoes programs offline. Versions and change-log lines arrive under the ids
// the phone gave them and are stored once; overrides are replaced, so an
// undone one arrives deleted. One transaction, so the log matches the plan.
import { and, eq, inArray, ne, or, sql } from "drizzle-orm";
import type { ProgramUpload } from "@topset/schema/programSync.ts";
import { programs, programVersions } from "../db/programs.ts";
import type { Caller, Deps } from "./caller.ts";
import { unknownExercises } from "./customExercises.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { sweepProposals } from "./proposals.ts";
import { writeUploadedOverrides } from "./sessionOverrides.ts";
import { writeUploadedChanges } from "./uploadedChanges.ts";
import { writeMeta } from "./rows.ts";
import type { Write } from "./writes.ts";

type StoredVersion = Pick<typeof programVersions.$inferSelect, "id" | "programId" | "number">;

/** Every exercise the upload names: in its new versions, and swapped in by its overrides. */
function exerciseIds(upload: ProgramUpload): string[] {
  const planned = upload.versions.flatMap((version) =>
    version.days.flatMap((day) => day.prescriptions.map((item) => item.exercise_id)),
  );
  const swapped = upload.overrides.flatMap((override) =>
    override.changes.flatMap((op) => (op.op === "swap_exercise" ? [op.exercise_id] : [])),
  );
  return [...planned, ...swapped];
}

/** The caller's versions of this program, and any version anywhere under an id the upload uses. */
async function storedVersions(write: Write, upload: ProgramUpload): Promise<StoredVersion[]> {
  const ids = upload.versions.map((version) => version.id);
  return write.tx
    .select({ id: programVersions.id, programId: programVersions.programId, number: programVersions.number })
    .from(programVersions)
    .where(
      and(
        eq(programVersions.athleteId, write.caller.athleteId),
        ids.length === 0
          ? eq(programVersions.programId, upload.id)
          : or(eq(programVersions.programId, upload.id), inArray(programVersions.id, ids)),
      ),
    );
}

const conflict = (message: string): Failure =>
  failure("not_allowed", { message, fix: "Read GET /v1/programs and rebuild the program from it." });

/** The versions to insert, or why the upload disagrees with what is stored. */
function newVersions(upload: ProgramUpload, stored: readonly StoredVersion[]) {
  const byId = new Map(stored.map((version) => [version.id, version]));
  const numbers = new Set(stored.filter((version) => version.programId === upload.id).map((version) => version.number));
  const fresh = [];
  for (const version of upload.versions) {
    const found = byId.get(version.id);
    if (found !== undefined && (found.programId !== upload.id || found.number !== version.number)) {
      return conflict(`Version ${version.id} is stored as another program's or another number.`);
    }
    if (found !== undefined) {
      continue;
    }
    if (numbers.has(version.number)) {
      return conflict(`Version ${version.number} of this program is stored under another id.`);
    }
    numbers.add(version.number);
    fresh.push(version);
  }
  return fresh;
}

/** The newest version's id once the upload is stored. */
function currentVersionId(upload: ProgramUpload, stored: readonly StoredVersion[]) {
  const all = [...stored.filter((version) => version.programId === upload.id), ...upload.versions];
  return all.reduce<StoredVersion | ProgramUpload["versions"][number] | undefined>(
    (best, version) => (best === undefined || version.number > best.number ? version : best),
    undefined,
  )?.id;
}

async function writeProgramRow(write: Write, upload: ProgramUpload, current: StoredVersion["id"]) {
  const { tx, caller, now } = write;
  const fields = {
    name: upload.name,
    goal: upload.goal,
    status: upload.status,
    currentVersionId: current,
    startedOn: upload.started_on,
    endedOn: upload.ended_on,
    resumes: upload.resumes,
    // Left out by a phone from before phases, which leaves what is stored.
    ...(upload.phase === undefined ? {} : { phase: upload.phase }),
    origin: upload.origin,
  };
  if (upload.status === "active") {
    // One active program at a time: the phone sends the one it replaced too, but maybe later.
    await tx
      .update(programs)
      .set({ status: "inactive", updatedAt: now, updatedBy: caller.actor, rev: sql`${programs.rev} + 1` })
      .where(and(eq(programs.athleteId, caller.athleteId), eq(programs.status, "active"), ne(programs.id, upload.id)));
  }
  await tx
    .insert(programs)
    .values({ id: upload.id, ...writeMeta(caller, now), ...fields })
    .onConflictDoUpdate({
      target: [programs.athleteId, programs.id],
      set: { ...fields, updatedAt: now, updatedBy: caller.actor, rev: sql`${programs.rev} + 1` },
    });
}

async function writeVersions(write: Write, upload: ProgramUpload, fresh: ProgramUpload["versions"]) {
  if (fresh.length === 0) {
    return;
  }
  const { tx, caller, now } = write;
  await tx.insert(programVersions).values(
    fresh.map((version) => ({
      ...writeMeta(caller, now),
      createdAt: new Date(version.created_at),
      id: version.id,
      programId: upload.id,
      number: version.number,
      parentVersionId: version.parent_version_id,
      weeks: version.weeks,
      deload: version.deload,
      ramp: version.ramp,
      schedule: version.schedule,
      progression: version.progression,
      effectiveFromWeek: version.effective_from_week,
      reason: version.reason,
      proposalId: version.proposal_id,
      editedByUser: version.edited_by_user,
      days: version.days,
    })),
  );
}

/** Stores a program from the phone. Returns null when stored, or why it can't be. */
export async function saveProgram(deps: Deps, caller: Caller, upload: ProgramUpload): Promise<Failure | null> {
  const now = deps.now();
  return deps.db.transaction(async (tx) => {
    const write = { tx, caller, now };
    const unknown = await unknownExercises(tx, caller, exerciseIds(upload));
    if (unknown.length > 0) {
      return failure("unknown_exercise", {
        message: `No exercise with id ${unknown.join(", ")}.`,
        fix: "Send each custom exercise with PUT /v1/exercises/:id before the program that uses it.",
      });
    }
    const [existing] = await tx
      .select({ status: programs.status, deletedAt: programs.deletedAt })
      .from(programs)
      .where(and(eq(programs.athleteId, caller.athleteId), eq(programs.id, upload.id)))
      .for("update");
    if (existing?.deletedAt !== null && existing?.deletedAt !== undefined) {
      // Deleted on a phone: an upload sent before, retried after or from another phone leaves it deleted.
      return null;
    }
    if (existing?.status === "draft") {
      return conflict("This program is an AI's draft that hasn't been accepted.");
    }
    const stored = await storedVersions(write, upload);
    const fresh = newVersions(upload, stored);
    if (!Array.isArray(fresh)) {
      return fresh;
    }
    const current = currentVersionId(upload, stored);
    if (current === undefined) {
      return failure("invalid_input", { message: "A new program needs its versions.", fix: "Send version 1." });
    }
    await writeProgramRow(write, upload, current);
    await writeVersions(write, upload, fresh);
    await writeUploadedOverrides(write, upload.id, upload.overrides);
    await writeUploadedChanges(write, upload.id, upload.changes);
    await sweepProposals(write);
    return null;
  });
}
