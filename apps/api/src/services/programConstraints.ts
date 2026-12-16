// Checks a program against the lifter's constraints ("left shoulder, no
// overhead pressing"). Constraints are the lifter's own words, so this matches
// the body area to the movement patterns that load it and flags each one for
// the AI to weigh; it never refuses a program on its own.
import type { Constraint } from "@topset/schema/athlete.ts";
import type { ProgramDay } from "@topset/schema/program.ts";
import { constraintArea } from "@topset/training/constraintAreas.ts";
import { exerciseById } from "./catalog.ts";

export interface ConstraintCheck {
  readonly constraint: string;
  readonly status: "ok" | "conflict";
  readonly note: string;
}

function checkOne(constraint: Constraint, days: readonly ProgramDay[]): ConstraintCheck {
  const rule = constraintArea(constraint);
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
