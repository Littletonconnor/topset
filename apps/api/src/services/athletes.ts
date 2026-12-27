// The signed-in athlete's own record.
import { and, eq, isNull, sql } from "drizzle-orm";
import type { Athlete, AthleteProfile } from "@topset/schema/athlete.ts";
import { athletes } from "../db/athletes.ts";
import type { Caller, Deps } from "./caller.ts";
import { metaOf, writeMeta } from "./rows.ts";

/**
 * The name the phone sends when the lifter left theirs empty in setup: the
 * contract needs one. AIs are told not to call the lifter by it.
 */
const PHONE_PLACEHOLDER_NAME = "Lifter";

/** The lifter gave no name of their own. */
export const isUnnamed = (athlete: Pick<Athlete, "display_name">): boolean =>
  athlete.display_name === PHONE_PLACEHOLDER_NAME;

/** The lifter's name for a sentence an AI reads, or "the lifter" ("The lifter" to open one) when they gave none. */
export const lifterName = (athlete: Pick<Athlete, "display_name">, opensSentence = false): string => {
  if (!isUnnamed(athlete)) {
    return athlete.display_name;
  }
  return opensSentence ? "The lifter" : "the lifter";
};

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
    basics_answered: row.basicsAnswered,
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
    ...(profile.basics_answered === undefined ? {} : { basicsAnswered: profile.basics_answered }),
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
