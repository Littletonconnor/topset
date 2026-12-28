// A new program in several phases: the later ones are checked like the first,
// keyed and snapped the same way, and dated one after another. They stay in the
// draft; the phone stores each as a program of its own once the lifter accepts.
import type { PhaseSpec, ProgramDay, ProgramSpec } from "@topset/schema/program.ts";
import type { ProgramPhase } from "@topset/schema/programPhase.ts";
import type { ProgramID } from "@topset/schema/ids.ts";
import { addDays } from "@topset/training/weeks.ts";
import { plural, shortDate } from "./display.ts";
import type { Finding } from "./programNormalize.ts";
import { checkProgram } from "./programValidate.ts";
import type { ValidatedProgram, ValidationInputs } from "./programValidate.ts";

export interface ValidatedPhases extends ValidatedProgram {
  /** The later phases as the draft stores them: every day keyed, loads snapped. */
  readonly later: readonly KeyedPhase[];
}

type KeyedPhase = Omit<PhaseSpec, "days"> & { readonly days: ProgramDay[] };

/** What the first phase is called when the sender names only the later ones. */
const FIRST_PHASE = "Phase 1";

/** One phase as a program on its own, which is how it runs. */
function asProgram(spec: ProgramSpec, phase: PhaseSpec): ProgramSpec {
  return { ...phase, name: spec.name, goal: spec.goal };
}

/** A finding in a later phase says which, in its path for the sender and in its words for the lifter. */
const inPhase =
  (phase: PhaseSpec, index: number) =>
  (finding: Finding): Finding => ({
    ...finding,
    path: `later_phases[${index}].${finding.path}`,
    message: `${phase.name}: ${finding.message}`,
  });

/**
 * The checks for every phase. The stats and the fit are the first phase's, which
 * is what the lifter starts. A later phase under a muscle's weekly band only
 * warns: one that peaks or rests a muscle does it on purpose.
 */
export function checkPhases(spec: ProgramSpec, inputs: ValidationInputs): ValidatedPhases {
  const first = checkProgram(spec, inputs);
  const phases = spec.later_phases ?? [];
  if (phases.length === 0) {
    return { ...first, later: [] };
  }
  const { newProgram: _, ...asChange } = inputs;
  const checked = phases.map((phase, index) => {
    const { output, days } = checkProgram(asProgram(spec, phase), asChange);
    const label = inPhase(phase, index);
    return {
      phase: { ...phase, days },
      errors: output.errors.map(label),
      warnings: output.warnings.map(label),
      snapped: output.normalized.loads_snapped.map(({ path, from_lb, to_lb, why }) => ({
        path: `later_phases[${index}].${path}`,
        from_lb,
        to_lb,
        why,
      })),
    };
  });
  const errors = [...first.output.errors, ...checked.flatMap((one) => one.errors)];
  const valid = errors.length === 0;
  const count = plural(phases.length + 1, "phase");
  return {
    days: first.days,
    later: checked.map((one) => one.phase),
    output: {
      ...first.output,
      valid,
      headline: valid
        ? `${count}. The first: ${first.output.headline}`
        : `Not valid: ${plural(errors.length, "error")} in ${count}. Fix them and validate again.`,
      errors,
      warnings: [...first.output.warnings, ...checked.flatMap((one) => one.warnings)],
      normalized: {
        ...first.output.normalized,
        loads_snapped: [...first.output.normalized.loads_snapped, ...checked.flatMap((one) => one.snapped)],
      },
    },
  };
}

/**
 * The draft as it is stored: every phase's days keyed and snapped as its version
 * will keep them, so every reader of the draft (the app's review, the accept)
 * sees one exercise per slot under the same keys.
 */
export function storedSpec(spec: ProgramSpec, { days, later }: ValidatedPhases) {
  return { ...spec, days, ...(later.length === 0 ? {} : { later_phases: later }) };
}

/** The first phase's place in its series; null for a program with one. */
export function firstPhase(spec: ProgramSpec, id: ProgramID): ProgramPhase | null {
  const later = spec.later_phases?.length ?? 0;
  return later === 0 ? null : { series_id: id, number: 1, of: later + 1, name: spec.phase_name ?? FIRST_PHASE };
}

/** " Heavier follows on Feb 1 and Peak on Mar 1, each when the one before it ends." Empty with one phase. */
export function phasesFollow(spec: ProgramSpec, startOn: string): string {
  const phases = spec.later_phases ?? [];
  if (phases.length === 0) {
    return "";
  }
  let starts = addDays(startOn, spec.weeks * 7);
  const dated = phases.map((phase) => {
    const line = `${phase.name} on ${shortDate(starts)}`;
    starts = addDays(starts, phase.weeks * 7);
    return line;
  });
  return ` Then ${dated.join(", ")}, each when the one before it ends.`;
}
