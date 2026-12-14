// The lifter's own exercises. The phone makes them in the exercise chooser
// and sends each one whole; programs may name them next to catalog slugs.
import { and, asc, eq, inArray, isNull, sql } from "drizzle-orm";
import type { CustomExercise, CustomExerciseSpec } from "@topset/schema/exercise.ts";
import type { DistanceUnit, Tracking } from "@topset/schema/vocab.ts";
import { CustomExerciseID } from "@topset/schema/ids.ts";
import type { Database, Transaction } from "../db/client.ts";
import { customExercises } from "../db/customExercises.ts";
import type { Caller, Deps } from "./caller.ts";
import { exerciseById } from "./catalog.ts";
import { metaOf, writeMeta } from "./rows.ts";

type Row = typeof customExercises.$inferSelect;

function fields(spec: CustomExerciseSpec) {
  return {
    name: spec.name,
    aliases: spec.aliases,
    movementPattern: spec.movement_pattern,
    primaryMuscles: spec.primary_muscles,
    secondaryMuscles: spec.secondary_muscles,
    equipment: spec.equipment,
    loadingType: spec.loading_type,
    mechanic: spec.mechanic,
    laterality: spec.laterality,
    tracking: spec.tracking,
    icon: spec.icon,
    equipmentBadge: spec.equipment_badge,
  };
}

/** A custom exercise's distance scale: yd or m for a carry, mi or km for cardio, none otherwise. */
export function distanceUnitFor(tracking: Tracking): DistanceUnit | null {
  if (tracking === "weight_distance") {
    return "short";
  }
  return tracking === "distance_time" ? "long" : null;
}

function toCustomExercise(row: Row): CustomExercise {
  return {
    id: row.id,
    ...metaOf(row),
    name: row.name,
    aliases: row.aliases,
    movement_pattern: row.movementPattern,
    primary_muscles: row.primaryMuscles,
    secondary_muscles: row.secondaryMuscles,
    equipment: row.equipment,
    loading_type: row.loadingType,
    mechanic: row.mechanic,
    laterality: row.laterality,
    tracking: row.tracking,
    distance_unit: distanceUnitFor(row.tracking),
    icon: row.icon,
    equipment_badge: row.equipmentBadge,
  };
}

/** Creates or replaces one of the caller's custom exercises; saving a deleted one restores it. */
export async function saveCustomExercise(deps: Deps, caller: Caller, spec: CustomExerciseSpec): Promise<void> {
  const meta = writeMeta(caller, deps.now());
  await deps.db
    .insert(customExercises)
    .values({ id: spec.id, ...meta, ...fields(spec) })
    .onConflictDoUpdate({
      target: [customExercises.athleteId, customExercises.id],
      set: {
        ...fields(spec),
        updatedAt: meta.updatedAt,
        updatedBy: meta.updatedBy,
        deletedAt: null,
        rev: sql`${customExercises.rev} + 1`,
      },
    });
}

/** Deletes one of the caller's custom exercises; false when there is none to delete. */
export async function deleteCustomExercise(deps: Deps, caller: Caller, id: CustomExerciseID): Promise<boolean> {
  const now = deps.now();
  const deleted = await deps.db
    .update(customExercises)
    .set({ deletedAt: now, updatedAt: now, updatedBy: caller.actor, rev: sql`${customExercises.rev} + 1` })
    .where(
      and(
        eq(customExercises.athleteId, caller.athleteId),
        eq(customExercises.id, id),
        isNull(customExercises.deletedAt),
      ),
    )
    .returning({ id: customExercises.id });
  return deleted.length > 0;
}

/** The caller's custom exercises, oldest first. */
export async function listCustomExercises(deps: Deps, caller: Caller): Promise<CustomExercise[]> {
  const rows = await deps.db
    .select()
    .from(customExercises)
    .where(and(eq(customExercises.athleteId, caller.athleteId), isNull(customExercises.deletedAt)))
    .orderBy(asc(customExercises.createdAt), asc(customExercises.id));
  return rows.map(toCustomExercise);
}

/** The ids that are neither catalog slugs nor the caller's own exercises, in one query. */
export async function unknownExercises(
  db: Database | Transaction,
  caller: Caller,
  ids: Iterable<string>,
): Promise<string[]> {
  const notCatalog = [...new Set(ids)].filter((id) => exerciseById(id) === undefined);
  const custom = notCatalog.flatMap((id) => {
    const parsed = CustomExerciseID.safeParse(id);
    return parsed.success ? [parsed.data] : [];
  });
  if (custom.length === 0) {
    return notCatalog;
  }
  const found = await db
    .select({ id: customExercises.id })
    .from(customExercises)
    .where(
      and(
        eq(customExercises.athleteId, caller.athleteId),
        inArray(customExercises.id, custom),
        isNull(customExercises.deletedAt),
      ),
    );
  const known = new Set<string>(found.map((row) => row.id));
  return notCatalog.filter((id) => !known.has(id));
}

/**
 * The name to show for each id: the catalog's, else the caller's own exercise's (deleted ones
 * included, since logged sets still name them), else the id itself. One query, only when an id is
 * outside the catalog.
 */
export async function exerciseNames(
  deps: Deps,
  caller: Caller,
  ids: Iterable<string>,
): Promise<ReadonlyMap<string, string>> {
  const unique = [...new Set(ids)];
  const custom = unique.flatMap((id) => {
    const parsed = exerciseById(id) === undefined ? CustomExerciseID.safeParse(id) : null;
    return parsed?.success === true ? [parsed.data] : [];
  });
  const rows =
    custom.length === 0
      ? []
      : await deps.db
          .select({ id: customExercises.id, name: customExercises.name })
          .from(customExercises)
          .where(and(eq(customExercises.athleteId, caller.athleteId), inArray(customExercises.id, custom)));
  const own = new Map<string, string>(rows.map((row) => [row.id, row.name]));
  return new Map(unique.map((id) => [id, exerciseById(id)?.name ?? own.get(id) ?? id]));
}
