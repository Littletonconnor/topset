// What the app keeps for a lifter that is no record of its own: goals set on
// the phone, answers to its questions, small choices, the profile photo and
// the routes of runs. The phone alone reads it, so a value is text only the app
// understands, and the server holds it so signing out, or a new phone, loses
// nothing. Nothing here reaches MCP, a friend or an export.
import { z } from "zod";
import { MetricUpload, MetricBatch } from "./body.ts";
import { Instant } from "./primitives.ts";

/** "weight.goal", "route/ses_1/outdoor-run": where the phone keeps it. */
export const KeptKey = z.string().regex(/^[A-Za-z0-9][A-Za-z0-9._:/-]{0,199}$/, "Expected a kept key");

/** The longest value stored, in characters. */
export const KEPT_VALUE_MAX = 400_000;
/** The largest file stored, in bytes: in base64 it still fits one request. */
export const KEPT_FILE_MAX_BYTES = 700_000;
/** Routes start with this, and go with Delete all data; the profile photo stays, as it does on the phone. */
export const ROUTE_KEY_START = "route/";
/** Progress photos, which versions of the app before 29 December 2026 still send. No longer kept. */
export const PROGRESS_PHOTO_KEY_START = "photo/";

/** One value; null once the lifter took it away. */
export const KeptItem = z.object({ key: KeptKey, value: z.string().max(KEPT_VALUE_MAX).nullable() });

/** PUT /v1/kept: the values that changed on the phone. */
export const KeptItemsSpec = z.object({ items: z.array(KeptItem).min(1).max(500) });

/** The first 16 hex digits of the file's SHA-256. */
export const KeptFileVersion = z.string().regex(/^[0-9a-f]{16}$/, "Expected a file version");

/** One file without its bytes; the version is null once the lifter deleted it. */
export const KeptFileStamp = z.object({ key: KeptKey, version: KeptFileVersion.nullable() });

/** GET /v1/kept: what changed since the phone last read, deletions included. */
export const Kept = z.object({
  items: z.array(KeptItem),
  files: z.array(KeptFileStamp),
  /** Send it as `since` next time. */
  as_of: Instant,
});

export const KeptQuery = z.object({
  /** Leave it out for everything, as a phone does when a lifter signs in. */
  since: Instant.optional(),
});

/** PUT /v1/kept/file: the profile photo or a route; null bytes delete it. Four base64 characters carry three bytes. */
export const KeptFileSpec = z.object({
  key: KeptKey,
  bytes_base64: z
    .base64()
    .min(1)
    .max(Math.ceil(KEPT_FILE_MAX_BYTES / 3) * 4)
    .nullable(),
});

export const KeptFileQuery = z.object({ key: KeptKey });

export const KeptFile = z.object({ key: KeptKey, bytes_base64: z.base64() });

/** One body metric as the phone sent it, with where it came from. */
export const StoredMetric = MetricUpload.omit({ deleted: true }).extend({ provider: MetricBatch.shape.provider });

/** GET /v1/metrics: every body metric still kept, oldest first, for a phone a lifter just signed in on. */
export const MetricList = z.object({ metrics: z.array(StoredMetric) });

/** The schemas above that openapi.json names, for contract.ts. */
export const KEPT_SCHEMAS = {
  Kept,
  KeptItem,
  KeptItemsSpec,
  KeptFileStamp,
  KeptFileSpec,
  KeptFile,
  StoredMetric,
  MetricList,
};

export type KeptItemsSpec = z.infer<typeof KeptItemsSpec>;
export type KeptFileSpec = z.infer<typeof KeptFileSpec>;
export type KeptFile = z.infer<typeof KeptFile>;
export type Kept = z.infer<typeof Kept>;
export type MetricList = z.infer<typeof MetricList>;
