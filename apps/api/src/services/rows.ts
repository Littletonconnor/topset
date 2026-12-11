// Turns a row's owner and audit columns into the contract's rowMeta fields, and
// makes the columns for a new or updated row from the caller.
import type { Actor } from "@topset/schema/attribution.ts";
import type { AthleteID } from "@topset/schema/ids.ts";
import type { Caller } from "./caller.ts";

export interface MetaRow {
  readonly athleteId: AthleteID;
  readonly createdAt: Date;
  readonly createdBy: Actor;
  readonly updatedAt: Date;
  readonly updatedBy: Actor;
  readonly rev: number;
  readonly deletedAt: Date | null;
}

export function metaOf(row: MetaRow) {
  return {
    athlete_id: row.athleteId,
    created_at: row.createdAt.toISOString(),
    created_by: row.createdBy,
    updated_at: row.updatedAt.toISOString(),
    updated_by: row.updatedBy,
    rev: row.rev,
    deleted_at: row.deletedAt?.toISOString() ?? null,
  };
}

/** Owner and audit columns for a row the caller writes. The owner always comes from the caller. */
export function writeMeta(caller: Caller, now: Date) {
  return {
    athleteId: caller.athleteId,
    createdAt: now,
    createdBy: caller.actor,
    updatedAt: now,
    updatedBy: caller.actor,
  };
}

export const instantOrNull = (value: Date | null): string | null => value?.toISOString() ?? null;
export const dateOrNull = (value: string | null): Date | null => (value === null ? null : new Date(value));
