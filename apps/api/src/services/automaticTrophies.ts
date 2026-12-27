// The trophies the challenges that start themselves gave: one for each month
// won, counted beside the ones from challenges a lifter sent.
import { and, eq, inArray } from "drizzle-orm";
import type { TrophyCount } from "@topset/schema/challengeParts.ts";
import type { AthleteID } from "@topset/schema/ids.ts";
import { AUTOMATIC_TROPHY } from "@topset/training/challengeTrophies.ts";
import { automaticMonths } from "../db/automaticChallenges.ts";
import type { Caller, Deps } from "./caller.ts";

export type MonthWon = Pick<typeof automaticMonths.$inferSelect, "athleteId" | "kind">;

/** Every month the caller and the given lifters won. Callers pass only the caller's friends. */
export const monthsWon = async (deps: Deps, caller: Caller, friendIds: readonly AthleteID[]): Promise<MonthWon[]> =>
  deps.db
    .select({ athleteId: automaticMonths.athleteId, kind: automaticMonths.kind })
    .from(automaticMonths)
    .where(and(inArray(automaticMonths.athleteId, [caller.athleteId, ...friendIds]), eq(automaticMonths.won, true)));

/** Someone's trophies with one more for each month they won. */
export function withMonths(
  trophies: readonly TrophyCount[],
  months: readonly MonthWon[],
  whose: AthleteID,
): TrophyCount[] {
  const counts = new Map(trophies.map(({ kind, count }) => [kind, count]));
  for (const { kind } of months.filter((month) => month.athleteId === whose)) {
    const trophy = AUTOMATIC_TROPHY[kind];
    counts.set(trophy, (counts.get(trophy) ?? 0) + 1);
  }
  return [...counts].map(([kind, count]) => ({ kind, count }));
}
