// validate_program: every phase of a new program checked against the lifter's
// own gym, schedule and settings, with nothing saved.
import type { ProgramSpec } from "@topset/schema/program.ts";
import type { MuscleGroup } from "@topset/schema/vocab.ts";
import type { Caller, Deps } from "./caller.ts";
import { countNewLifts } from "./programFit.ts";
import { checkPhases } from "./programPhases.ts";
import type { ValidatedPhases } from "./programPhases.ts";
import { readContext } from "./readContext.ts";
import { getSetup } from "./setup.ts";

/** validate_program: the checks for a whole new program, groups the lifter asked to keep under their range aside. */
export async function validateProgram(
  deps: Deps,
  caller: Caller,
  input: {
    readonly program: ProgramSpec;
    readonly keep_under_range?: readonly MuscleGroup[] | undefined;
    readonly as_written: boolean;
  },
): Promise<ValidatedPhases> {
  const days = input.program.days.map((day) => ({ prescriptions: day.prescriptions }));
  const [context, setup, newLifts] = await Promise.all([
    readContext(deps, caller),
    getSetup(deps, caller),
    countNewLifts(deps, caller, days),
  ]);
  return checkPhases(input.program, {
    athlete: context.athlete,
    setup,
    today: context.today,
    newLifts,
    newProgram: { keepUnderRange: input.keep_under_range ?? [], asWritten: input.as_written },
  });
}
