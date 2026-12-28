// Body metrics the phone reads from Apple Health or the lifter types into
// Topset. Each batch belongs to one source per athlete, made on its first
// upload; each metric is matched by its external id, so a resent day replaces
// its value instead of adding another, and a deleted one is marked deleted.
import { and, asc, eq, inArray, isNotNull, isNull, sql } from "drizzle-orm";
import type { MetricBatch, MetricUpload } from "@topset/schema/body.ts";
import type { MetricList } from "@topset/schema/kept.ts";
import { DataSourceID, MetricID } from "@topset/schema/ids.ts";
import { dataSources, metrics } from "../db/metrics.ts";
import type { Transaction } from "../db/client.ts";
import type { Caller, Deps } from "./caller.ts";
import { newId } from "./ids.ts";
import { writeMeta } from "./rows.ts";

type Meta = ReturnType<typeof writeMeta>;

/** The caller's source for a provider, made the first time it sends anything. */
async function sourceFor(tx: Transaction, meta: Meta, provider: MetricBatch["provider"]): Promise<DataSourceID> {
  const seen = { lastSyncAt: meta.updatedAt, status: "connected" as const };
  const [row] = await tx
    .insert(dataSources)
    .values({ id: newId("src", DataSourceID), ...meta, provider, ...seen })
    .onConflictDoUpdate({
      target: [dataSources.athleteId, dataSources.provider],
      set: { ...seen, updatedAt: meta.updatedAt, updatedBy: meta.updatedBy, deletedAt: null },
    })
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

/** Every metric the caller's phones sent and haven't deleted, oldest first. */
export async function listMetrics(deps: Deps, caller: Caller): Promise<MetricList> {
  const rows = await deps.db
    .select({
      type: metrics.type,
      value: metrics.value,
      measuredAt: metrics.measuredAt,
      localDate: metrics.localDate,
      externalId: metrics.externalId,
      provider: dataSources.provider,
    })
    .from(metrics)
    .innerJoin(dataSources, and(eq(dataSources.athleteId, metrics.athleteId), eq(dataSources.id, metrics.sourceId)))
    .where(
      and(
        eq(metrics.athleteId, caller.athleteId),
        isNull(metrics.deletedAt),
        isNotNull(metrics.externalId),
        inArray(dataSources.provider, ["apple_health", "manual"]),
      ),
    )
    .orderBy(asc(metrics.localDate), asc(metrics.externalId));
  return {
    metrics: rows.flatMap((row) =>
      row.externalId === null || (row.provider !== "apple_health" && row.provider !== "manual")
        ? []
        : [
            {
              type: row.type,
              value: row.value,
              measured_at: row.measuredAt.toISOString(),
              local_date: row.localDate,
              external_id: row.externalId,
              provider: row.provider,
            },
          ],
    ),
  };
}
