// What the app keeps for the lifter: values it alone reads, the profile photo
// and the routes of runs. The last one sent wins. Only the lifter's own phones
// read any of it: no AI, no friend.
import { createHash } from "node:crypto";
import { and, asc, eq, gte, isNotNull, ne, sql } from "drizzle-orm";
import type { SQL } from "drizzle-orm";
import type { PgColumn } from "drizzle-orm/pg-core";
import { KEPT_FILE_MAX_BYTES, PROGRESS_PHOTO_KEY_START } from "@topset/schema/kept.ts";
import type { Kept, KeptFile, KeptFileSpec, KeptItemsSpec } from "@topset/schema/kept.ts";
import { keptFiles, keptItems } from "../db/kept.ts";
import type { Caller, Deps } from "./caller.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { writeMeta } from "./rows.ts";

/** One lifter's profile photo and routes together: thousands of runs. */
export const KEPT_SPACE_BYTES = 40_000_000;
/** A write stamped just before the last read may have landed just after it, so each read looks back this far. */
const OVERLAP_MS = 60_000;

const versionOf = (bytes: Buffer): string => createHash("sha256").update(bytes).digest("hex").slice(0, 16);

/** On a first read a deleted row says nothing; later it tells a phone to delete its copy. */
const changed = (updatedAt: PgColumn, held: PgColumn, since: Date | null): SQL =>
  since === null ? isNotNull(held) : gte(updatedAt, since);

/** Everything kept, or what changed since `since`, deletions included. Files come without their bytes. */
export async function getKept(deps: Deps, caller: Caller, since: Date | null): Promise<Kept> {
  const asOf = new Date(deps.now().getTime() - OVERLAP_MS);
  const [items, files] = await Promise.all([
    deps.db
      .select({ key: keptItems.key, value: keptItems.value })
      .from(keptItems)
      .where(and(eq(keptItems.athleteId, caller.athleteId), changed(keptItems.updatedAt, keptItems.value, since)))
      .orderBy(asc(keptItems.key)),
    deps.db
      .select({ key: keptFiles.key, version: keptFiles.version, held: sql<boolean>`${keptFiles.bytes} is not null` })
      .from(keptFiles)
      .where(and(eq(keptFiles.athleteId, caller.athleteId), changed(keptFiles.updatedAt, keptFiles.bytes, since)))
      .orderBy(asc(keptFiles.key)),
  ]);
  return {
    items,
    files: files.map(({ key, version, held }) => ({ key, version: held ? version : null })),
    as_of: asOf.toISOString(),
  };
}

const itemColumns = ({ key, value }: KeptItemsSpec["items"][number], meta: ReturnType<typeof writeMeta>) => ({
  ...meta,
  key,
  value,
});

/** Stores each value in place of the one before it. */
export async function putKeptItems(deps: Deps, caller: Caller, spec: KeptItemsSpec): Promise<void> {
  const meta = writeMeta(caller, deps.now());
  const last = new Map(spec.items.map((item) => [item.key, item]));
  await deps.db
    .insert(keptItems)
    .values([...last.values()].map((item) => itemColumns(item, meta)))
    .onConflictDoUpdate({
      target: [keptItems.athleteId, keptItems.key],
      set: {
        value: sql`excluded.value`,
        updatedAt: meta.updatedAt,
        updatedBy: meta.updatedBy,
        rev: sql`${keptItems.rev} + 1`,
      },
    });
}

/** The bytes of the caller's files other than `key`. */
async function spaceUsed(deps: Deps, caller: Caller, key: string): Promise<number> {
  const [row] = await deps.db
    .select({ total: sql<string>`coalesce(sum(${keptFiles.size}), 0)` })
    .from(keptFiles)
    .where(and(eq(keptFiles.athleteId, caller.athleteId), ne(keptFiles.key, key)));
  return Number(row?.total ?? 0);
}

/**
 * Stores the profile photo or a route, or empties it when the lifter deleted it. A progress photo
 * is refused: an older app then keeps it on the phone, says so at sign-out, and syncs the rest.
 */
export async function putKeptFile(deps: Deps, caller: Caller, spec: KeptFileSpec): Promise<Failure | null> {
  if (spec.key.startsWith(PROGRESS_PHOTO_KEY_START)) {
    return spec.bytes_base64 === null
      ? null
      : failure("invalid_input", {
          message: "Topset no longer keeps progress photos.",
          fix: "Keep it in your photo library.",
        });
  }
  const bytes = spec.bytes_base64 === null ? null : Buffer.from(spec.bytes_base64, "base64");
  const size = bytes?.length ?? 0;
  if (size > KEPT_FILE_MAX_BYTES || (size > 0 && (await spaceUsed(deps, caller, spec.key)) + size > KEPT_SPACE_BYTES)) {
    return failure("invalid_input", {
      message: "There is no room for that file.",
      fix: "Keep it on the phone, or delete older runs first.",
    });
  }
  const meta = writeMeta(caller, deps.now());
  const file = { bytes, size, version: versionOf(bytes ?? Buffer.alloc(0)) };
  await deps.db
    .insert(keptFiles)
    .values({ ...meta, key: spec.key, ...file })
    .onConflictDoUpdate({
      target: [keptFiles.athleteId, keptFiles.key],
      set: { ...file, updatedAt: meta.updatedAt, updatedBy: meta.updatedBy, rev: sql`${keptFiles.rev} + 1` },
    });
  return null;
}

/** One of the caller's files; not found once deleted. */
export async function getKeptFile(deps: Deps, caller: Caller, key: string): Promise<KeptFile | Failure> {
  const [row] = await deps.db
    .select({ bytes: keptFiles.bytes })
    .from(keptFiles)
    .where(and(eq(keptFiles.athleteId, caller.athleteId), eq(keptFiles.key, key)));
  return row?.bytes === undefined || row.bytes === null
    ? failure("not_found", { message: "There is no such file.", fix: "Read /v1/kept for the files there are." })
    : { key, bytes_base64: row.bytes.toString("base64") };
}
