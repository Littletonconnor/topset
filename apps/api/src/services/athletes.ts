// The signed-in athlete's own record.
import { and, eq, isNull, sql } from "drizzle-orm";
import type { Athlete, AthleteProfile } from "@topset/schema/athlete.ts";
import { athletes } from "../db/athletes.ts";
import type { Caller, Deps } from "./caller.ts";
import { metaOf, writeMeta } from "./rows.ts";

export async function getAthlete(deps: Deps, caller: Caller): Promise<Athlete | null> {
  const [row] = await deps.db
    .select()
    .from(athletes)
    .where(and(eq(athletes.id, caller.athleteId), isNull(athletes.deletedAt)));
  if (row === undefined) {
    return null;
  }
  return {
    id: row.id,
    ...metaOf(row),
    display_name: row.displayName,
    tz: row.tz,
    experience: row.experience,
    goal: row.goal,
    goal_note: row.goalNote,
    schedule: row.schedule,
    constraints: row.constraints,
    exercise_notes: row.exerciseNotes,
    bodyweight_lb: row.bodyweightLb,
    birth_year: row.birthYear,
    sex: row.sex,
  };
}

function profileColumns(profile: AthleteProfile) {
  return {
    displayName: profile.display_name,
    tz: profile.tz,
    experience: profile.experience,
    goal: profile.goal,
    goalNote: profile.goal_note,
    schedule: profile.schedule,
    constraints: profile.constraints,
    ...(profile.exercise_notes === undefined ? {} : { exerciseNotes: profile.exercise_notes }),
    bodyweightLb: profile.bodyweight_lb,
    birthYear: profile.birth_year,
    sex: profile.sex,
  };
}

/**
 * Creates or replaces the caller's own profile, as setup and Settings › Profile
 * leave it on the phone. The id is the caller's: a profile can't name another
 * lifter. Saving restores a deleted profile, like every other upload.
 */
export async function saveAthlete(deps: Deps, caller: Caller, profile: AthleteProfile): Promise<void> {
  const meta = writeMeta(caller, deps.now());
  const columns = profileColumns(profile);
  await deps.db
    .insert(athletes)
    .values({ id: caller.athleteId, ...meta, ...columns })
    .onConflictDoUpdate({
      target: athletes.id,
      set: {
        ...columns,
        updatedAt: meta.updatedAt,
        updatedBy: meta.updatedBy,
        deletedAt: null,
        rev: sql`${athletes.rev} + 1`,
      },
    });
}
