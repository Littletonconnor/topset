// Body: raw metrics from wearables or manual entry, the daily readiness derived
// from them, and the links to each source.
import { z } from "zod";
import { rowMeta } from "./attribution.ts";
import { DataSourceID, MetricID } from "./ids.ts";
import { Instant, LocalDate } from "./primitives.ts";
import { ReadinessBand } from "./log.ts";

/** The unit is in the name. */
export const MetricType = z.enum([
  "hrv_ms",
  "resting_hr_bpm",
  "sleep_min",
  "recovery_score",
  "bodyweight_lb",
  "steps",
  "active_kcal",
]);

export const Metric = z.object({
  id: MetricID,
  ...rowMeta,
  type: MetricType,
  value: z.number(),
  measured_at: Instant,
  /** Sleep counts toward the day you wake up. */
  local_date: LocalDate,
  source_id: DataSourceID,
  /** The provider's id; unique with source, so re-syncs don't duplicate. */
  external_id: z.string().max(128).nullable(),
});

export const ReadinessInput = z.object({
  metric: MetricType,
  value: z.number(),
  baseline: z.number(),
  delta_pct: z.number(),
  effect: z.enum(["up", "neutral", "down"]),
});

/** One per day, derived from Metric. Server-computed; no client writes it. */
export const Readiness = z.object({
  ...rowMeta,
  local_date: LocalDate,
  /** none: under 14 days of data. */
  band: ReadinessBand,
  /** null when band is none. */
  score: z.number().int().min(0).max(100).nullable(),
  inputs: z.array(ReadinessInput),
  /** Days in the baseline, up to 30. */
  baseline_days: z.number().int().min(0).max(30),
  /** "readiness-v1", so old scores can be explained. */
  algorithm: z.string().min(1).max(32),
});

/** A wearable link. Its OAuth tokens are server-only and never part of this contract. */
export const DataSource = z.object({
  id: DataSourceID,
  ...rowMeta,
  provider: z.enum(["apple_health", "whoop", "oura", "garmin", "manual"]),
  status: z.enum(["connected", "needs_reauth", "revoked"]),
  last_sync_at: Instant.nullable(),
});

export type Metric = z.infer<typeof Metric>;
export type Readiness = z.infer<typeof Readiness>;
export type DataSource = z.infer<typeof DataSource>;
