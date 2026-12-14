// Body metrics the phone reads from Apple Health or the lifter types into
// Topset. Each batch belongs to one source per athlete, made on its first
// upload; each metric is matched by its external id, so a resent day replaces
// its value instead of adding another, and a deleted one is marked deleted.
import { and, eq, sql } from "drizzle-orm";
import type { MetricBatch, MetricUpload } from "@topset/schema/body.ts";
import { DataSourceID, MetricID } from "@topset/schema/ids.ts";
import { dataSources, metrics } from "../db/metrics.ts";
import type { Transaction } from "../db/client.ts";
import type { Caller, Deps } from "./caller.ts";
import { newId } from "./ids.ts";
import { writeMeta } from "./rows.ts";

type Meta = ReturnType<typeof writeMeta>;

/** The caller's source for a provider, made the first time it sends anything. */
async function sourceFor(tx: Transaction, meta: Meta, provider: MetricBatch["provider"]): Promise<DataSourceID> {
  await tx
    .insert(dataSources)
    .values({ id: newId("src", DataSourceID), ...meta, provider, status: "connected" })
    .onConflictDoNothing({ target: [dataSources.athleteId, dataSources.provider] });
  const [row] = await tx
    .update(dataSources)
    .set({
      lastSyncAt: meta.updatedAt,
      status: "connected",
      updatedAt: meta.updatedAt,
      updatedBy: meta.updatedBy,
      deletedAt: null,
    })
    .where(and(eq(dataSources.athleteId, meta.athleteId), eq(dataSources.provider, provider)))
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

function metricColumns(metric: MetricUpload, sourceId: DataSourceID, meta: Meta) {
  return {
    id: newId("met", MetricID),
    ...meta,
    type: metric.type,
    value: metric.value,
    measuredAt: new Date(metric.measured_at),
    localDate: metric.local_date,
    sourceId,
    externalId: metric.external_id,
    deletedAt: metric.deleted === true ? meta.updatedAt : null,
  };
}

/** Stores a batch for the caller: new days are added, days sent before are replaced, restored or deleted. */
export async function saveMetrics(deps: Deps, caller: Caller, batch: MetricBatch): Promise<void> {
  const now = deps.now();
  await deps.db.transaction(async (tx) => {
    const meta = writeMeta(caller, now);
    const sourceId = await sourceFor(tx, meta, batch.provider);
    const rows = lastPerExternalId(batch.metrics).map((metric) => metricColumns(metric, sourceId, meta));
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
          deletedAt: sql`excluded.deleted_at`,
          rev: sql`${metrics.rev} + 1`,
        },
      });
  });
}
