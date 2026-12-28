// propose_program: a whole new program as a draft. It is stored as a draft
// Program with version 1, which the app shows on "Review new program"; nothing
// about the current program changes until the lifter accepts.
import { ProgramID, VersionID } from "@topset/schema/ids.ts";
import { ProposeProgramOutput } from "@topset/schema/mcp/writeProgram.ts";
import type { ProposeProgramInput } from "@topset/schema/mcp/writeProgram.ts";
import { addDays, weekStart } from "@topset/training/weeks.ts";
import type { z } from "zod";
import { programs, programVersions } from "../db/programs.ts";
import type { Caller, Deps } from "./caller.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { plural, shortDate } from "./display.ts";
import { newId } from "./ids.ts";
import { getActiveProgram } from "./programs.ts";
import { checkPhases, firstPhase, phasesFollow, storedSpec } from "./programPhases.ts";
import type { ValidatedPhases } from "./programPhases.ts";
import { PROPOSAL_LIFETIME_DAYS, appLink, insertProposal } from "./proposals.ts";
import { readContext } from "./readContext.ts";
import { getSetup } from "./setup.ts";
import { lintFields } from "./voiceLint.ts";
import { guardedWrite } from "./writeGuard.ts";
import type { Write } from "./writes.ts";
import type { Diff } from "@topset/schema/audit.ts";
import { unknownExercise } from "./catalog.ts";
import type { ProgramDay, ProgramSpec } from "@topset/schema/program.ts";
import { lifterName } from "./athletes.ts";

type Input = z.infer<typeof ProposeProgramInput>;
type Output = z.input<typeof ProposeProgramOutput>;

const DAY_MS = 86_400_000;

/** The first Monday after today, the default start. */
export const nextMonday = (today: string): string => addDays(weekStart(today), 7);

export function invalidProgram(errors: readonly { code: string; path: string; message: string }[]): Failure {
  const unknown = errors.find((error) => error.code === "unknown_exercise");
  if (unknown !== undefined) {
    const id = /"([^"]+)"/.exec(unknown.message)?.[1] ?? "";
    return unknownExercise(id);
  }
  return failure(
    "invalid_input",
    {
      message: `The program has ${errors.length} error(s): ${errors[0]?.message ?? ""}`,
      fix: "Fix details.errors; validate_program shows the same checks.",
    },
    { errors },
  );
}

async function insertDraft(
  { tx, caller, now }: Write,
  draft: { spec: ProgramSpec; days: ProgramDay[]; startOn: string; reason: string },
) {
  const programId = newId("prg", ProgramID);
  const versionId = newId("ver", VersionID);
  const meta = {
    athleteId: caller.athleteId,
    createdAt: now,
    createdBy: caller.actor,
    updatedAt: now,
    updatedBy: caller.actor,
  };
  await tx.insert(programs).values({
    id: programId,
    ...meta,
    name: draft.spec.name,
    goal: draft.spec.goal,
    status: "draft",
    currentVersionId: versionId,
    startedOn: draft.startOn,
    phase: firstPhase(draft.spec, programId),
    origin: "ai",
  });
  await tx.insert(programVersions).values({
    id: versionId,
    ...meta,
    programId,
    number: 1,
    weeks: draft.spec.weeks,
    deload: draft.spec.deload,
    ramp: draft.spec.ramp,
    schedule: draft.spec.schedule,
    progression: draft.spec.progression,
    effectiveFromWeek: 1,
    reason: draft.reason,
    days: draft.days,
  });
  return programId;
}

/** The review card for a new program: one line per day, a later phase's days under its name. */
function newProgramDiff({ days, later }: ValidatedPhases): Diff {
  const phases = [{ days, where: "" }, ...later.map((phase) => ({ days: phase.days, where: `${phase.name}: ` }))];
  return {
    from_version: null,
    to_version: 1,
    effective_from_week: 1,
    items: phases.flatMap((phase) =>
      phase.days.map((day) => ({
        kind: "day_added" as const,
        where: `${phase.where}${day.name}`,
        slot_key: null,
        from: null,
        to: `${day.name} · ${plural(day.prescriptions.length, "exercise")}`,
      })),
    ),
    unchanged: null,
  };
}

/** What accepting does, so the model can tell the lifter before they tap. */
function acceptMessage(
  lifter: string,
  { spec, startOn }: { spec: ProgramSpec; startOn: string },
  running: string | null,
): string {
  const ends = running === null ? "" : ` and ends ${running}`;
  return `Sent to the app for review. Nothing changes until ${lifter} accepts it; accepting starts it on ${shortDate(startOn)}${ends}.${phasesFollow(spec, startOn)}`;
}

export async function proposeProgram(deps: Deps, caller: Caller, input: Input): Promise<Output | Failure> {
  const title = input.title ?? input.program.name;
  const lint = lintFields({ reason: input.reason, title });
  if (lint !== null) {
    return lint;
  }
  const [context, setup, active] = await Promise.all([
    readContext(deps, caller),
    getSetup(deps, caller),
    getActiveProgram(deps, caller),
  ]);
  const checked = checkPhases(input.program, {
    athlete: context.athlete,
    setup,
    today: context.today,
    newProgram: { keepUnderRange: input.keep_under_range ?? [], asWritten: input.as_written },
  });
  if (!checked.output.valid) {
    return invalidProgram(checked.output.errors);
  }
  const request = {
    output: ProposeProgramOutput,
    tool: "propose_program",
    idempotencyKey: input.idempotency_key,
    input,
    proposal: true,
  };
  return guardedWrite(deps, caller, {
    ...request,
    run: async (write): Promise<Output | Failure> => {
      const startOn = input.program.start_on ?? nextMonday(context.today);
      const draft = { spec: input.program, days: checked.days, startOn, reason: input.reason };
      const programId = await insertDraft(write, draft);
      const { row, changeId, warnings } = await insertProposal(write, {
        kind: "new_program",
        subject: "new",
        programId,
        baseVersionId: null,
        title,
        reason: input.reason,
        payload: storedSpec(input.program, checked),
        diff: newProgramDiff(checked),
        warnings: checked.output.warnings.map((warning) => warning.message),
        expiresAt: new Date(write.now.getTime() + PROPOSAL_LIFETIME_DAYS * DAY_MS),
        idempotencyKey: input.idempotency_key,
      });
      return {
        status: "pending",
        change_id: changeId,
        app_link: appLink(row.id),
        message: acceptMessage(lifterName(context.athlete), draft, active?.program.name ?? null),
        warnings: [...row.warnings, ...warnings],
        proposal: { id: row.id, kind: "new_program", title },
      };
    },
  });
}
