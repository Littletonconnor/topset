// What a program's link carries: the plan alone. The sender's weights, maxes
// and notes stay with them, and every lift is written so a friend's own sets
// find its weight.
import { and, eq, isNull } from "drizzle-orm";
import { CustomExerciseSpec } from "@topset/schema/exercise.ts";
import type { SharedProgram } from "@topset/schema/friendProgram.ts";
import type { AthleteID, ProgramID } from "@topset/schema/ids.ts";
import type { Prescription } from "@topset/schema/program.ts";
import type { Target } from "@topset/schema/target.ts";
import { athletes } from "../db/athletes.ts";
import { programLinks } from "../db/programPeople.ts";
import { userCaller } from "./caller.ts";
import type { Deps } from "./caller.ts";
import { listCustomExercises } from "./customExercises.ts";
import { normalCode } from "./friendLinks.ts";
import { getProgram } from "./programs.ts";
import type { ActiveProgram } from "./programs.ts";

/** What travels with a link. */
export type SharedPlan = Omit<SharedProgram, "athlete_id" | "display_name" | "own_program_id" | "full">;

/** A working link: who sent it, their program, and the plan a friend starts from it. */
export interface ProgramLink {
  readonly code: string;
  readonly id: AthleteID;
  readonly name: string;
  readonly programId: ProgramID;
  /** When it was made. */
  readonly sentAt: Date;
  readonly plan: SharedPlan;
}

/** A target as anyone can start it: what the sender lifts comes off, and the friend's own sets find their weight. */
function openTarget(target: Target): Target {
  switch (target.kind) {
    case "load":
    case "assisted": {
      return { kind: "rpe" };
    }
    case "pct_e1rm": {
      return { ...target, max_lb: null };
    }
    case "bodyweight": {
      return { ...target, added_lb: null };
    }
    case "time":
    case "distance": {
      return { ...target, load_lb: null };
    }
    case "rpe": {
      return target;
    }
  }
}

/** The effort a lift with no weight and no effort written for it aims at: 2 reps left. */
const USUAL_RPE = { min: 8, max: 8 };

function openSlot(slot: Prescription): Prescription {
  const target = openTarget(slot.target);
  return {
    ...slot,
    target,
    rpe: target.kind === "rpe" ? (slot.rpe ?? USUAL_RPE) : slot.rpe,
    step_lb: null,
    note: null,
  };
}

/** The plan as a link shows it, with the exercises of the sender's own that it names. */
async function sharedPlan(deps: Deps, sender: AthleteID, { program, version }: ActiveProgram): Promise<SharedPlan> {
  const days = version.days.map((day) => ({ ...day, prescriptions: day.prescriptions.map(openSlot) }));
  const named = new Set<string>(days.flatMap((day) => day.prescriptions.map((slot) => slot.exercise_id)));
  const own = await listCustomExercises(deps, userCaller(sender));
  return {
    name: program.name,
    goal: program.goal,
    weeks: version.weeks,
    deload: version.deload,
    ramp: version.ramp,
    schedule: version.schedule,
    progression: version.progression,
    days,
    exercises: own.filter((exercise) => named.has(exercise.id)).map((exercise) => CustomExerciseSpec.parse(exercise)),
  };
}

/**
 * The program a link names, or null once its sender stopped it, deleted the program or left. Anyone holding
 * the link may read it, signed in or not: the sender sent it to show it.
 */
export async function openProgramLink(deps: Deps, code: string): Promise<ProgramLink | null> {
  const [row] = await deps.db
    .select({
      code: programLinks.code,
      id: athletes.id,
      name: athletes.displayName,
      programId: programLinks.programId,
      sentAt: programLinks.createdAt,
    })
    .from(programLinks)
    .innerJoin(athletes, eq(athletes.id, programLinks.athleteId))
    .where(and(eq(programLinks.code, normalCode(code)), isNull(athletes.deletedAt)));
  if (row === undefined) {
    return null;
  }
  const found = await getProgram(deps, userCaller(row.id), row.programId);
  return found === null || found.program.status === "draft"
    ? null
    : { ...row, plan: await sharedPlan(deps, row.id, found) };
}
