// Checks a program against the lifter's constraints ("left shoulder, no
// overhead pressing"). Constraints are the lifter's own words, so this matches
// the body area to the movement patterns that load it and flags each one for
// the AI to weigh; it never refuses a program on its own.
import type { Constraint } from "@topset/schema/athlete.ts";
import type { ProgramDay } from "@topset/schema/program.ts";
import type { MovementPattern } from "@topset/schema/vocab.ts";
import { exerciseById } from "./catalog.ts";

interface AreaRule {
  readonly words: RegExp;
  readonly patterns: readonly MovementPattern[];
  /** "overhead pressing", for the ok note. */
  readonly label: string;
}

const AREAS: readonly AreaRule[] = [
  {
    words: /shoulder|delt|rotator/i,
    patterns: ["vertical_push", "upright_row", "dip", "olympic"],
    label: "overhead pressing, dips or upright rows",
  },
  {
    words: /knee|patell|acl|menisc/i,
    patterns: ["squat", "lunge", "knee_extension"],
    label: "squats, lunges or leg extensions",
  },
  { words: /low(er)? back|lumbar|spine|disc/i, patterns: ["hinge", "olympic"], label: "hinges or Olympic lifts" },
  { words: /elbow|tricep/i, patterns: ["elbow_extension", "dip"], label: "elbow extensions or dips" },
  { words: /wrist|forearm/i, patterns: ["wrist", "grip"], label: "wrist or grip work" },
  {
    words: /hip|groin/i,
    patterns: ["hip_adduction", "hip_abduction", "lunge"],
    label: "hip adduction, abduction or lunges",
  },
  { words: /neck/i, patterns: ["neck", "shrug"], label: "neck work or shrugs" },
];

export interface ConstraintCheck {
  readonly constraint: string;
  readonly status: "ok" | "conflict";
  readonly note: string;
}

function checkOne(constraint: Constraint, days: readonly ProgramDay[]): ConstraintCheck {
  const rule = AREAS.find((area) => area.words.test(`${constraint.area} ${constraint.note}`));
  if (rule === undefined) {
    return {
      constraint: constraint.area,
      status: "ok",
      note: `No automatic check for "${constraint.area}"; respect the note.`,
    };
  }
  const hits = days.flatMap((day) =>
    day.prescriptions.flatMap((item) => {
      const exercise = exerciseById(item.exercise_id);
      return exercise !== undefined && rule.patterns.includes(exercise.movement_pattern)
        ? [`${exercise.name} on ${day.name}`]
        : [];
    }),
  );
  if (hits.length === 0) {
    return { constraint: constraint.area, status: "ok", note: `No ${rule.label} found.` };
  }
  return {
    constraint: constraint.area,
    status: "conflict",
    note: `${hits.slice(0, 3).join("; ")}. Check against: ${constraint.note}`.slice(0, 280),
  };
}

export function constraintChecks(constraints: readonly Constraint[], days: readonly ProgramDay[]): ConstraintCheck[] {
  return constraints.map((constraint) => checkOne(constraint, days));
}
