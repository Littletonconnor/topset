// The lifter's latest weigh-in, typed into Topset or read from Apple Health.
// Reads use it over the profile's bodyweight, so a lift with no history starts
// from what the lifter weighs now.
import { and, desc, eq, isNull } from "drizzle-orm";
import { metrics } from "../db/metrics.ts";
import type { Caller, Deps } from "./caller.ts";

export async function latestBodyweight(deps: Deps, caller: Caller): Promise<{ value: number; date: string } | null> {
  const [row] = await deps.db
    .select({ value: metrics.value, date: metrics.localDate })
    .from(metrics)
    .where(and(eq(metrics.athleteId, caller.athleteId), eq(metrics.type, "bodyweight_lb"), isNull(metrics.deletedAt)))
    .orderBy(desc(metrics.measuredAt))
    .limit(1);
  return row ?? null;
}
