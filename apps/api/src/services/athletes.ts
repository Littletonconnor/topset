// The signed-in athlete's own record.
import { and, eq, isNull } from "drizzle-orm";
import type { Athlete } from "@topset/schema/athlete.ts";
import { athletes } from "../db/athletes.ts";
import type { Caller, Deps } from "./caller.ts";
import { metaOf } from "./rows.ts";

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
    bodyweight_lb: row.bodyweightLb,
    birth_year: row.birthYear,
    sex: row.sex,
  };
}
