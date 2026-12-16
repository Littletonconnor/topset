// validate_program: checks a ProgramSpec without saving it and returns what
// the lifter's review screen would show. propose_program runs the same checks
// and refuses a program with errors, so models validate until valid is true.
import type { Athlete } from "@topset/schema/athlete.ts";
import type { ValidateProgramOutput } from "@topset/schema/mcp/writeProgram.ts";
import type { ProgramDay, ProgramSpec } from "@topset/schema/program.ts";
import type { z } from "zod";
import type { Caller, Deps } from "./caller.ts";
import { plural } from "./display.ts";
import { programErrors, scheduleWarnings } from "./programChecks.ts";
import { constraintChecks } from "./programConstraints.ts";
import { methodologyWarnings } from "./programMethodology.ts";
import { normalizeProgram } from "./programNormalize.ts";
import { programStats, statsWarnings } from "./programStats.ts";
import { readContext } from "./readContext.ts";
import { getSetup } from "./setup.ts";
import type { Setup } from "./setup.ts";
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
    ...programErrors(spec, normalized.days, { today: inputs.today, equipment }),
    ...noteFindings(spec),
  ];
  const stats = programStats(normalized.days, {
    compound_s: settings.rest_compound_s,
    accessory_s: settings.rest_accessory_s,
  });
  const warnings = [
    ...statsWarnings(stats, inputs.athlete.schedule.session_minutes),
    ...scheduleWarnings(normalized.days, inputs.athlete.schedule.days),
    ...methodologyWarnings(spec, normalized.days, inputs.athlete.experience),
  ];
  const valid = errors.length === 0;
  const output: Output = {
    valid,
    headline: headline(valid, stats, errors.length),
    errors,
    warnings,
    stats,
    constraint_checks: constraintChecks(inputs.athlete.constraints, normalized.days),
    normalized: { keys_assigned: normalized.keysAssigned, loads_snapped: normalized.loadsSnapped },
  };
  return { output, days: normalized.days };
}

export async function validateProgram(deps: Deps, caller: Caller, spec: ProgramSpec): Promise<ValidatedProgram> {
  const [context, setup] = await Promise.all([readContext(deps, caller), getSetup(deps, caller)]);
  return checkProgram(spec, { athlete: context.athlete, setup, today: context.today });
}
