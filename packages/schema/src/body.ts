// Body: raw metrics from wearables or manual entry, the daily readiness derived
// from them, and the links to each source.
import { z } from "zod";
import { rowMeta } from "./attribution.ts";
import { DataSourceID, MetricID } from "./ids.ts";
import { Instant, LocalDate } from "./primitives.ts";
import { ReadinessBand } from "./log.ts";

/** Body measurements, stored in inches and shown in centimetres to a lifter who reads kilograms. */
export const MEASUREMENT_TYPES = [
  "waist_in",
  "chest_in",
  "hips_in",
  "neck_in",
  "shoulders_in",
  "upper_arm_in",
  "forearm_in",
  "thigh_in",
  "calf_in",
] as const;

/** What the lifter logs about their body: weight, body fat and each measurement. */
export const BODY_TYPES = ["bodyweight_lb", "body_fat_pct", ...MEASUREMENT_TYPES] as const;

/** Every metric type; the unit is in the name. */
export const METRIC_TYPES = [
  "hrv_ms",
  "resting_hr_bpm",
  "sleep_min",
  "recovery_score",
  "steps",
  "active_kcal",
  ...BODY_TYPES,
] as const;

export const MetricType = z.enum(METRIC_TYPES);

export const BodyMetricType = z.enum(BODY_TYPES);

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

/** Where metrics come from. Apple Health is read on the phone; the others link on the server. */
export const DataSourceProvider = z.enum(["apple_health", "whoop", "oura", "garmin", "manual"]);

/**
 * One metric as the phone sends it: one value per type per day, already
 * averaged or summed on the phone. The external id names the day and type, so
 * sending the same day again replaces its value instead of adding a second.
 */
export const MetricUpload = z.object({
  type: MetricType,
  value: z.number().min(0),
  measured_at: Instant,
  /** Sleep counts toward the day you wake up. */
  local_date: LocalDate,
  external_id: z.string().min(1).max(128),
  /** True removes the day's value: an entry the lifter deleted in Topset. */
  deleted: z.boolean().optional(),
});

/**
 * POST /v1/metrics: a batch from one source. Idempotent, so the outbox can
 * resend. "manual" is what the lifter typed into Topset; "apple_health" is
 * what the phone read from Health, never Topset's own entries read back.
 */
export const MetricBatch = z.object({
  provider: z.enum(["apple_health", "manual"]),
  metrics: z.array(MetricUpload).min(1).max(500),
});

/** A wearable link. Its OAuth tokens are server-only and never part of this contract. */
export const DataSource = z.object({
  id: DataSourceID,
  ...rowMeta,
  provider: DataSourceProvider,
  status: z.enum(["connected", "needs_reauth", "revoked"]),
  last_sync_at: Instant.nullable(),
});

export type Metric = z.infer<typeof Metric>;
export type Readiness = z.infer<typeof Readiness>;
export type DataSource = z.infer<typeof DataSource>;
export type MetricUpload = z.infer<typeof MetricUpload>;
export type BodyMetricType = z.infer<typeof BodyMetricType>;
export type MetricBatch = z.infer<typeof MetricBatch>;
