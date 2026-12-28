// The program get_program is asked for, the active one or one the lifter ran
// before, with the past ones listed beside it.
import type { ProgramID } from "@topset/schema/ids.ts";
import type { GetProgramOutput } from "@topset/schema/mcp/readPlan.ts";
import type { z } from "zod";
import type { Caller, Deps } from "./caller.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { pastPrograms } from "./pastPrograms.ts";
import { getActiveProgram, getProgram } from "./programs.ts";
import type { ActiveProgram } from "./programs.ts";
import { readContext } from "./readContext.ts";
import type { ReadContext } from "./readContext.ts";

type Past = z.input<typeof GetProgramOutput>["past"];

/** A past program as get_program lists it. */
function pastLine({ program, version }: ActiveProgram): Past {
  const { id, started_on, ended_on, phase } = program;
  const name = phase === null ? program.name : `${program.name}, ${phase.name}`;
  return started_on === null || ended_on === null ? [] : [{ id, name, started_on, ended_on, weeks: version.weeks }];
}

const noProgram = (past: Past): Failure =>
  failure(
    "not_found",
    {
      message: "The lifter has no active program.",
      fix: "Read get_athlete, then build one with validate_program and propose_program. To read one from past, pass its id as program_id.",
    },
    { past },
  );

export interface FoundProgram {
  readonly context: ReadContext;
  readonly found: ActiveProgram;
  /** Up to where it is read: today, or its last day once it ended, since what came after belongs to the next one. */
  readonly until: string;
  readonly past: Past;
}

export async function findProgram(
  deps: Deps,
  caller: Caller,
  id: ProgramID | undefined,
): Promise<FoundProgram | Failure> {
  const [context, active] = await Promise.all([readContext(deps, caller), getActiveProgram(deps, caller)]);
  const ran = await pastPrograms(deps, caller, { context, active });
  const past = ran.flatMap(pastLine);
  if (id === undefined && active === null) {
    return noProgram(past);
  }
  const found =
    id === undefined ? active : (ran.find((one) => one.program.id === id) ?? (await getProgram(deps, caller, id)));
  if (found === null) {
    return failure("not_found", {
      message: `No program with id ${id}.`,
      fix: "Leave out program_id for the active program.",
    });
  }
  const ended = found.program.ended_on;
  return { context, found, past, until: ended !== null && ended < context.today ? ended : context.today };
}
