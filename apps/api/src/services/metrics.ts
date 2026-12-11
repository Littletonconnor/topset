// Body metrics the phone reads from Apple Health. Each batch belongs to one
// source per athlete, made on its first upload; each metric is matched by its
// external id, so a resent day replaces its value instead of adding another.
import { and, eq, sql } from "drizzle-orm";
import type { MetricBatch, MetricUpload } from "@topset/schema/body.ts";
import { DataSourceID, MetricID } from "@topset/schema/ids.ts";
import { dataSources, metrics } from "../db/metrics.ts";
import type { Transaction } from "../db/client.ts";
import type { Caller, Deps } from "./caller.ts";
import { newId } from "./ids.ts";
import { writeMeta } from "./rows.ts";

/** The caller's source for a provider, made the first time it sends anything. */
async function sourceFor(
  tx: Transaction,
  caller: Caller,
  provider: MetricBatch["provider"],
  now: Date,
): Promise<DataSourceID> {
  await tx
    .insert(dataSources)
    .values({ id: newId("src", DataSourceID), ...writeMeta(caller, now), provider, status: "connected" })
    .onConflictDoNothing({ target: [dataSources.athleteId, dataSources.provider] });
  const [row] = await tx
    .update(dataSources)
    .set({ lastSyncAt: now, status: "connected", updatedAt: now, updatedBy: caller.actor, deletedAt: null })
    .where(and(eq(dataSources.athleteId, caller.athleteId), eq(dataSources.provider, provider)))
    .returning({ id: dataSources.id });
  if (row === undefined) {
    throw new Error("the data source was just written");
  }
  return row.id;
}

/** One metric per external id: the last one sent wins, as it would across two batches. */
function lastPerExternalId(uploads: readonly MetricUpload[]): MetricUpload[] {
  return [...new Map(uploads.map((upload) => [upload.external_id, upload])).values()];
}

/** Stores a batch for the caller: new days are added, days sent before are replaced and restored. */
export async function saveMetrics(deps: Deps, caller: Caller, batch: MetricBatch): Promise<void> {
  const now = deps.now();
  await deps.db.transaction(async (tx) => {
    const sourceId = await sourceFor(tx, caller, batch.provider, now);
    const rows = lastPerExternalId(batch.metrics).map((metric) => ({
      id: newId("met", MetricID),
      ...writeMeta(caller, now),
      type: metric.type,
      value: metric.value,
      measuredAt: new Date(metric.measured_at),
      localDate: metric.local_date,
      sourceId,
      externalId: metric.external_id,
    }));
    await tx
      .insert(metrics)
      .values(rows)
      .onConflictDoUpdate({
        target: [metrics.athleteId, metrics.sourceId, metrics.externalId],
        set: {
          type: sql`excluded.type`,
          value: sql`excluded.value`,
          measuredAt: sql`excluded.measured_at`,
          localDate: sql`excluded.local_date`,
          updatedAt: now,
          updatedBy: caller.actor,
          deletedAt: null,
          rev: sql`${metrics.rev} + 1`,
        },
      });
  });
}
