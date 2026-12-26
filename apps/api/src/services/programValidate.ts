// validate_program: checks a ProgramSpec without saving it and returns what
// the lifter's review screen would show. propose_program runs the same checks
// and refuses a program with errors, so models validate until valid is true.
import type { Athlete } from "@topset/schema/athlete.ts";
import type { ValidateProgramOutput } from "@topset/schema/mcp/writeProgram.ts";
import type { ProgramDay, ProgramSpec } from "@topset/schema/program.ts";
import type { MuscleGroup } from "@topset/schema/vocab.ts";
import type { z } from "zod";
import type { Caller, Deps } from "./caller.ts";
import { plural } from "./display.ts";
import { equipmentWarnings, programErrors, scheduleWarnings } from "./programChecks.ts";
import { constraintChecks } from "./programConstraints.ts";
import { methodologyWarnings } from "./programMethodology.ts";
import { countNewLifts, fitOf } from "./programFit.ts";
import { normalizeProgram } from "./programNormalize.ts";
import { groupsUnderRange, programStats, statsWarnings, underRangeErrors } from "./programStats.ts";
import { readContext } from "./readContext.ts";
import { getSetup } from "./setup.ts";
import type { Setup } from "./setup.ts";
import { weekWarnings } from "./weekChecks.ts";
import { lintText } from "./voiceLint.ts";

type Output = z.infer<typeof ValidateProgramOutput>;

export interface ValidatedProgram {
  readonly output: Output;
  /** The days as a version would store them: keyed, loads snapped. */
  readonly days: ProgramDay[];
}

interface ValidationInputs {
  readonly athlete: Pick<Athlete, "schedule" | "constraints" | "experience">;
  readonly setup: Pick<Setup, "gym" | "settings" | "defaulted">;
  readonly today: string;
  /**
   * A whole new program, which must reach every group's weekly band except
   * the ones the lifter asked to keep under it, unless the lifter brought it
   * as someone else wrote it. Left out for a change to a
   * running program, where the band is a warning.
   */
  readonly newProgram?: { readonly keepUnderRange: readonly MuscleGroup[]; readonly asWritten: boolean };
  /** Lifts in the program the lifter has never logged, for the fit check; 0 when not counted. */
  readonly newLifts?: number;
}

function noteFindings(spec: ProgramSpec) {
  const spans = spec.days.flatMap((day, i) =>
    day.prescriptions.flatMap((item, j) => {
      const note = item.note ?? "";
      return note === "" ? [] : lintText(`days[${i}].prescriptions[${j}].note`, note);
    }),
  );
  return spans.map((span) => ({ code: "lint_failed", path: span.field, message: span.message }));
}

function headline(valid: boolean, stats: Output["stats"], errors: number): string {
  if (!valid) {
    return `Not valid: ${plural(errors, "error")}. Fix them and validate again.`;
  }
  const mins = stats.minutes.map((day) => day.min);
  const [low, high] = [Math.min(...mins), Math.max(...mins)];
  const span = mins.length === 0 ? "" : `, ${low === high ? low : `${low}–${high}`} min a day`;
  return `Valid. ${plural(stats.sessions_per_week, "day")}, ${stats.sets_per_week} sets a week${span}.`;
}

/** The checks, from already-loaded inputs. */
export function checkProgram(spec: ProgramSpec, inputs: ValidationInputs): ValidatedProgram {
  const { gym, settings, defaulted } = inputs.setup;
  const normalized = normalizeProgram(spec, gym);
  const equipment = defaulted.includes("gym") ? null : gym.equipment;
  const errors = [
    ...normalized.errors,
    ...programErrors(spec, normalized.days, { today: inputs.today }),
    ...noteFindings(spec),
  ];
  const stats = programStats(normalized.days, {
    compound_s: settings.rest_compound_s,
    accessory_s: settings.rest_accessory_s,
  });
  const under =
    inputs.newProgram === undefined || inputs.newProgram.asWritten
      ? []
      : groupsUnderRange(spec, stats, {
          experience: inputs.athlete.experience,
          keepUnderRange: inputs.newProgram.keepUnderRange,
        });
  errors.push(...underRangeErrors(under));
  const warnings = [
    ...statsWarnings(
      stats,
      inputs.athlete.schedule.session_minutes,
      under.map((row) => row.group),
    ),
    ...equipmentWarnings(normalized.days, equipment),
    ...scheduleWarnings(normalized.days, inputs.athlete.schedule.days),
    ...weekWarnings(spec, normalized.days),
    ...methodologyWarnings(spec, normalized.days, inputs.athlete.experience),
  ];
  const valid = errors.length === 0;
  const output: Output = {
    valid,
    headline: headline(valid, stats, errors.length),
    errors,
    warnings,
    stats,
    fit: fitOf(
      spec,
      { days: normalized.days, stats },
      {
        athlete: inputs.athlete,
        gym: equipment === null ? null : { name: gym.name, equipment },
        newLifts: inputs.newLifts ?? 0,
      },
    ),
    constraint_checks: constraintChecks(inputs.athlete.constraints, normalized.days),
    normalized: { keys_assigned: normalized.keysAssigned, loads_snapped: normalized.loadsSnapped },
  };
  return { output, days: normalized.days };
}

/** validate_program: the checks for a whole new program, groups the lifter asked to keep under their range aside. */
export async function validateProgram(
  deps: Deps,
  caller: Caller,
  input: {
    readonly program: ProgramSpec;
    readonly keep_under_range?: readonly MuscleGroup[] | undefined;
    readonly as_written: boolean;
  },
): Promise<ValidatedProgram> {
  const days = input.program.days.map((day) => ({ prescriptions: day.prescriptions }));
  const [context, setup, newLifts] = await Promise.all([
    readContext(deps, caller),
    getSetup(deps, caller),
    countNewLifts(deps, caller, days),
  ]);
  return checkProgram(input.program, {
    athlete: context.athlete,
    setup,
    today: context.today,
    newLifts,
    newProgram: { keepUnderRange: input.keep_under_range ?? [], asWritten: input.as_written },
  });
}
