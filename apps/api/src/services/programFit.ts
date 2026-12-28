// The fit check validate_program returns: the same rows the lifter's program
// review shows first, from @topset/training's programFit. This file fills in
// what the math reads: the catalog's facts per lift, each day's minutes, the
// gym, the lifter's week and limits, and how many lifts they have never logged.
import { and, eq, inArray, isNull } from "drizzle-orm";
import type { Athlete } from "@topset/schema/athlete.ts";
import type { ProgramDay, ProgramSpec } from "@topset/schema/program.ts";
import type { Equipment } from "@topset/schema/equipment.ts";
import type { ExerciseID } from "@topset/schema/ids.ts";
import type { ProgramFit } from "@topset/schema/mcp/writeProgram.ts";
import type { FitExercise } from "@topset/training/fitTypes.ts";
import type { z } from "zod";
import { missingGear } from "@topset/training/gymGear.ts";
import { programFit } from "@topset/training/programFit.ts";
import { sessionExercises } from "../db/sessions.ts";
import type { Caller, Deps } from "./caller.ts";
import { exerciseById } from "./catalog.ts";
import type { ProgramStats } from "./programStats.ts";

export interface FitContext {
  readonly athlete: Pick<Athlete, "schedule" | "constraints" | "experience">;
  /** The default gym, or null when the lifter hasn't set one up. */
  readonly gym: {
    readonly name: string;
    readonly equipment: readonly Equipment[];
    readonly removed: ReadonlySet<ExerciseID>;
  } | null;
  /** Lifts in the program the lifter has never logged; 0 when unknown. */
  readonly newLifts: number;
}

function fitExercise(id: ExerciseID, sets: number, gym: FitContext["gym"]): FitExercise | null {
  const row = exerciseById(id);
  if (row === undefined) {
    return null;
  }
  const missing = gym === null ? [] : missingGear(row.equipment, new Set(gym.equipment));
  return {
    id,
    name: row.name,
    sets,
    movement_pattern: row.movement_pattern,
    primary_muscles: row.primary_muscles,
    secondary_muscles: row.secondary_muscles,
    missing_equipment: missing,
    removed: gym?.removed.has(id) ?? false,
  };
}

/** The fit check for a program whose days are already normalized and counted. */
export function fitOf(
  spec: Pick<ProgramSpec, "weeks" | "goal" | "schedule" | "focus">,
  week: { readonly days: readonly ProgramDay[]; readonly stats: ProgramStats },
  context: FitContext,
): z.infer<typeof ProgramFit> {
  const days = week.days.map((day, i) => ({
    name: day.name,
    weekday: day.weekday,
    minutes: week.stats.minutes[i]?.min ?? 0,
    exercises: day.prescriptions.flatMap((item) => fitExercise(item.exercise_id, item.sets, context.gym) ?? []),
  }));
  const fit = programFit({
    weeks: spec.weeks,
    goal: spec.goal,
    schedule: spec.schedule,
    days,
    lifter: {
      weekdays: context.athlete.schedule.days,
      session_minutes: context.athlete.schedule.session_minutes,
      experience: context.athlete.experience,
      constraints: context.athlete.constraints,
    },
    gym: context.gym === null ? null : { name: context.gym.name },
    focus: spec.focus,
    new_lifts: context.newLifts,
  });
  return { ...fit, rows: [...fit.rows] };
}

/** How many of the program's lifts the lifter has never logged: one indexed query. */
export async function countNewLifts(
  deps: Deps,
  caller: Caller,
  days: readonly { readonly prescriptions: readonly { readonly exercise_id: ExerciseID }[] }[],
): Promise<number> {
  const ids = [...new Set(days.flatMap((day) => day.prescriptions.map((item) => item.exercise_id)))];
  if (ids.length === 0) {
    return 0;
  }
  const logged = await deps.db
    .selectDistinct({ id: sessionExercises.exerciseId })
    .from(sessionExercises)
    .where(
      and(
        eq(sessionExercises.athleteId, caller.athleteId),
        inArray(sessionExercises.exerciseId, ids),
        isNull(sessionExercises.deletedAt),
      ),
    );
  return ids.length - logged.length;
}
