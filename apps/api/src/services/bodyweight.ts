// The lifter's latest weigh-in, typed into Topset or read from Apple Health.
// Reads use it over the profile's bodyweight, so a lift with no history starts
// from what the lifter weighs now.
import { and, desc, eq, isNull, sql } from "drizzle-orm";
import { athletes } from "../db/athletes.ts";
import { metrics } from "../db/metrics.ts";
import type { Caller, Deps } from "./caller.ts";

/** Newest first in the order of the metrics index, so the latest is one row read and not years of weigh-ins sorted. */
const NEWEST = [desc(metrics.localDate), desc(metrics.measuredAt)] as const;

/**
 * The latest weigh-in of the athlete a query over `athletes` is on, as a column of it. Names are written out: Drizzle
 * drops the table from a column's name in a query over one table, and "id" in here would be the weigh-in's own.
 */
export const latestWeighIn = () =>
  sql<number | null>`(select weigh_in.value from ${metrics} weigh_in where weigh_in.athlete_id = ${athletes}.id
    and weigh_in.type = 'bodyweight_lb' and weigh_in.deleted_at is null
    order by weigh_in.local_date desc, weigh_in.measured_at desc limit 1)`;

export async function latestBodyweight(deps: Deps, caller: Caller): Promise<{ value: number; date: string } | null> {
  const [row] = await deps.db
    .select({ value: metrics.value, date: metrics.localDate })
    .from(metrics)
    .where(and(eq(metrics.athleteId, caller.athleteId), eq(metrics.type, "bodyweight_lb"), isNull(metrics.deletedAt)))
    .orderBy(...NEWEST)
    .limit(1);
  return row ?? null;
}
