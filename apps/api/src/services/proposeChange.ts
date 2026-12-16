// propose_program_change: edits to the current version, addressed by stable
// keys. The diff is worked out now, so the model can describe the change in
// the words the lifter will see; accepting applies the same ops again.
import { ProposeProgramChangeOutput } from "@topset/schema/mcp/writeProgram.ts";
import type { ProposeProgramChangeInput } from "@topset/schema/mcp/writeProgram.ts";
import type { ProgramVersion } from "@topset/schema/program.ts";
import type { z } from "zod";
import type { Caller, Deps } from "./caller.ts";
import { failure, isFailure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { blockWeek } from "@topset/training/periods.ts";
import { blockOf } from "./periods.ts";
import { applyChange, planOf } from "./programChange.ts";
import type { AppliedChange } from "./programChange.ts";
import { checkProgram } from "./programValidate.ts";
import { loadProgram } from "./programs.ts";
import type { ActiveProgram } from "./programs.ts";
import { PROPOSAL_LIFETIME_DAYS, appLink, insertProposal } from "./proposals.ts";
import { invalidProgram } from "./proposeProgram.ts";
import { readContext } from "./readContext.ts";
import type { ReadContext } from "./readContext.ts";
import { getSetup } from "./setup.ts";
import { lintFields } from "./voiceLint.ts";
import { guardedWrite } from "./writeGuard.ts";
import { lifterName } from "./athletes.ts";

type Input = z.infer<typeof ProposeProgramChangeInput>;
type Output = z.input<typeof ProposeProgramChangeOutput>;

const DAY_MS = 86_400_000;

/** The week of the program today, or null before it starts. */
export function currentWeek(found: ActiveProgram, today: string): number | null {
  return blockWeek(blockOf(found), today);
}

function programProblem(found: ActiveProgram | null, input: Input): Failure | null {
  if (found === null) {
    return failure("not_found", {
      message: `No program with id ${input.program_id}.`,
      fix: "Use the program id from get_program.",
    });
  }
  if (found.program.status !== "active") {
    return failure("not_allowed", {
      message: `${found.program.name} is not the active program (${found.program.status}).`,
      fix: "Propose changes to the active program; get_program shows it.",
    });
  }
  if (found.version.number !== input.base_version) {
    return failure(
      "stale_base_version",
      {
        message: `The program is on version ${found.version.number}, not ${input.base_version}.`,
        fix: "Call get_program, then redo the change against the current version.",
      },
      { current_version: found.version.number },
    );
  }
  return null;
}

/** The week a change starts: next week by default, never a finished week, never past the end. */
export function effectiveWeek(requested: number | undefined, week: number | null, weeks: number): number | Failure {
  const now = week ?? 1;
  const effective = requested ?? (week === null ? 1 : Math.min(week + 1, weeks));
  if (effective < now || effective > weeks) {
    return failure("invalid_input", {
      message: `effective_from_week ${effective} must be between week ${now} and week ${weeks}.`,
      fix: "Leave it out for next week, or pick a week that hasn't finished.",
    });
  }
  return effective;
}

interface Prepared {
  readonly version: ProgramVersion;
  readonly applied: AppliedChange;
  readonly warnings: string[];
  readonly context: ReadContext;
}

async function prepare(deps: Deps, caller: Caller, input: Input): Promise<Prepared | Failure> {
  const [found, context, setup] = await Promise.all([
    loadProgram(deps.db, caller, input.program_id),
    readContext(deps, caller),
    getSetup(deps, caller),
  ]);
  const problem = programProblem(found, input);
  if (problem !== null || found === null) {
    return problem ?? failure("not_found", { message: "No program.", fix: "Call get_program." });
  }
  const week = currentWeek(found, context.today);
  const effective = effectiveWeek(input.effective_from_week, week, found.version.weeks);
  if (isFailure(effective)) {
    return effective;
  }
  const applied = applyChange(found.version, {
    changes: input.changes,
    effectiveFromWeek: effective,
    currentWeek: week,
  });
  if (isFailure(applied)) {
    return applied;
  }
  // The changed program runs through validate_program's checks: errors refuse it, and the warnings the
  // change makes new or worse ride along. One the program already had is not this change's news.
  const checks = { athlete: context.athlete, setup, today: context.today };
  const named = { name: found.program.name, goal: found.program.goal, focus: [] };
  const checked = checkProgram({ ...named, ...applied.plan }, checks);
  if (!checked.output.valid) {
    return invalidProgram(checked.output.errors);
  }
  const before = new Set(
    checkProgram({ ...named, ...planOf(found.version) }, checks).output.warnings.map((w) => w.message),
  );
  const warnings = checked.output.warnings.map((w) => w.message).filter((message) => !before.has(message));
  return { version: found.version, applied, warnings, context };
}

export async function proposeProgramChange(deps: Deps, caller: Caller, input: Input): Promise<Output | Failure> {
  const lint = lintFields({ reason: input.reason, title: input.title });
  if (lint !== null) {
    return lint;
  }
  const prepared = await prepare(deps, caller, input);
  if (isFailure(prepared)) {
    return prepared;
  }
  const request = {
    output: ProposeProgramChangeOutput,
    tool: "propose_program_change",
    idempotencyKey: input.idempotency_key,
    input,
    proposal: true,
  };
  return guardedWrite(deps, caller, {
    ...request,
    run: async ({ tx, now }): Promise<Output | Failure> => {
      const payload = {
        program_id: input.program_id,
        base_version: input.base_version,
        effective_from_week: prepared.applied.diff.effective_from_week,
        changes: input.changes,
      };
      const { row, changeId, warnings } = await insertProposal(
        { tx, caller, now },
        {
          kind: "program_change",
          subject: input.program_id,
          programId: input.program_id,
          baseVersionId: prepared.version.id,
          title: input.title,
          reason: input.reason,
          payload,
          diff: prepared.applied.diff,
          warnings: prepared.warnings,
          expiresAt: new Date(now.getTime() + PROPOSAL_LIFETIME_DAYS * DAY_MS),
          idempotencyKey: input.idempotency_key,
        },
      );
      return {
        status: "pending",
        change_id: changeId,
        app_link: appLink(row.id),
        message: `Sent to the app for review. Nothing changes until ${lifterName(prepared.context.athlete)} accepts it.`,
        warnings: [...prepared.warnings, ...warnings],
        proposal: { id: row.id, kind: "program_change", title: input.title },
        diff: prepared.applied.diff,
      };
    },
  });
}
