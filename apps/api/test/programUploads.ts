// Programs as the phone sends them, built from the week3 seed's active program
// under fresh ids, for tests of PUT /v1/programs.
import { ChangeID, CustomExerciseID, ProgramID, VersionID } from "@topset/schema/ids.ts";
import type { CustomExerciseSpec } from "@topset/schema/exercise.ts";
import type { ProgramUpload, ProgramVersionUpload } from "@topset/schema/programSync.ts";
import type { Caller, Deps } from "../src/services/caller.ts";
import { newId } from "../src/services/ids.ts";
import { getActiveProgram } from "../src/services/programs.ts";

const AT = "2026-12-15T18:00:00.000Z";

/** Version 1 of a new program, with the seeded program's days. */
export async function seededDays(deps: Deps, caller: Caller): Promise<ProgramVersionUpload["days"]> {
  const found = await getActiveProgram(deps, caller);
  if (found === null) {
    throw new Error("week3 seeds an active program");
  }
  return found.version.days;
}

export function versionUpload(
  days: ProgramVersionUpload["days"],
  number: number,
  parent: VersionID | null,
): ProgramVersionUpload {
  return {
    id: newId("ver", VersionID),
    number,
    parent_version_id: parent,
    weeks: 8,
    ramp: false,
    schedule: "set_days",
    deload: null,
    progression: { kind: "double", miss_limit: 2, miss_action: "hold" },
    effective_from_week: 1,
    reason: null,
    proposal_id: null,
    edited_by_user: false,
    days,
    created_at: AT,
  };
}

/** A new program the lifter built on the phone: version 1 and its change-log line. */
export function newProgramUpload(
  days: ProgramVersionUpload["days"],
  status: ProgramUpload["status"] = "inactive",
): ProgramUpload {
  const version = versionUpload(days, 1, null);
  return {
    id: newId("prg", ProgramID),
    name: "Phone Upper Lower",
    goal: "muscle",
    status,
    started_on: "2026-12-14",
    ended_on: null,
    resumes: [],
    origin: "built",
    versions: [version],
    overrides: [],
    changes: [
      {
        id: newId("chg", ChangeID),
        at: AT,
        action: "program.created",
        summary: "Built Phone Upper Lower",
        before_version_id: null,
        after_version_id: version.id,
        override_id: null,
        revert_of: null,
      },
    ],
  };
}

export function customExercise(name = "Belt Squat"): CustomExerciseSpec {
  return {
    id: newId("cx", CustomExerciseID),
    name,
    aliases: [],
    movement_pattern: "squat",
    primary_muscles: ["quads"],
    secondary_muscles: ["glutes"],
    equipment: ["machine"],
    loading_type: "machine",
    mechanic: "compound",
    laterality: "bilateral",
    tracking: "weight_reps",
    distance_unit: null,
    icon: "squat",
    equipment_badge: "machine",
  };
}
