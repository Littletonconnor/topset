// The lifter's gyms, sent whole from the phone. Exactly one is the default,
// and every load an AI suggests snaps to what it can load (services/setup.ts).
import { and, asc, desc, eq, isNull, ne, sql } from "drizzle-orm";
import type { Gym, GymSpec } from "@topset/schema/athlete.ts";
import type { GymID } from "@topset/schema/ids.ts";
import { gyms } from "../db/settings.ts";
import type { Caller, Deps } from "./caller.ts";
import { metaOf, writeMeta } from "./rows.ts";

type Row = typeof gyms.$inferSelect;

function columns(spec: GymSpec) {
  return {
    name: spec.name,
    isDefault: spec.is_default,
    barLb: spec.bar_lb,
    platesLb: spec.plates_lb,
    dumbbells: spec.dumbbells,
    machineStepLb: spec.machine_step_lb,
    equipment: spec.equipment,
    // A phone from before one of these leaves it out, and what is saved stays.
    ...(spec.own_equipment === undefined ? {} : { ownEquipment: spec.own_equipment }),
    ...(spec.removed_exercises === undefined ? {} : { removedExercises: spec.removed_exercises }),
  };
}

function toGym(row: Row): Gym {
  return {
    id: row.id,
    ...metaOf(row),
    name: row.name,
    is_default: row.isDefault,
    bar_lb: row.barLb,
    plates_lb: row.platesLb,
    dumbbells: row.dumbbells,
    machine_step_lb: row.machineStepLb,
    equipment: row.equipment,
    own_equipment: row.ownEquipment,
    removed_exercises: row.removedExercises,
  };
}

/** The caller's gyms, the default first, then oldest first. */
export async function listGyms(deps: Deps, caller: Caller): Promise<Gym[]> {
  const rows = await deps.db
    .select()
    .from(gyms)
    .where(and(eq(gyms.athleteId, caller.athleteId), isNull(gyms.deletedAt)))
    .orderBy(desc(gyms.isDefault), asc(gyms.createdAt), asc(gyms.id));
  return rows.map(toGym);
}

/**
 * Creates or replaces one of the caller's gyms; saving a deleted one restores
 * it. A gym sent as the default takes over from the one before, in the same
 * transaction, so there is never a moment with two.
 */
export async function saveGym(deps: Deps, caller: Caller, spec: GymSpec): Promise<void> {
  const meta = writeMeta(caller, deps.now());
  const fields = columns(spec);
  await deps.db.transaction(async (tx) => {
    if (spec.is_default) {
      await tx
        .update(gyms)
        .set({ isDefault: false, updatedAt: meta.updatedAt, updatedBy: meta.updatedBy, rev: sql`${gyms.rev} + 1` })
        .where(and(eq(gyms.athleteId, caller.athleteId), eq(gyms.isDefault, true), ne(gyms.id, spec.id)));
    }
    await tx
      .insert(gyms)
      .values({ id: spec.id, ...meta, ...fields })
      .onConflictDoUpdate({
        target: [gyms.athleteId, gyms.id],
        set: {
          ...fields,
          updatedAt: meta.updatedAt,
          updatedBy: meta.updatedBy,
          deletedAt: null,
          rev: sql`${gyms.rev} + 1`,
        },
      });
  });
}

/** Soft-deletes one of the caller's gyms. Returns false when the caller has no such gym. */
export async function deleteGym(deps: Deps, caller: Caller, id: GymID): Promise<boolean> {
  const now = deps.now();
  const deleted = await deps.db
    .update(gyms)
    // A deleted gym is never the default, so the next one sent can be.
    .set({ deletedAt: now, isDefault: false, updatedAt: now, updatedBy: caller.actor, rev: sql`${gyms.rev} + 1` })
    .where(and(eq(gyms.athleteId, caller.athleteId), eq(gyms.id, id), isNull(gyms.deletedAt)))
    .returning({ id: gyms.id });
  return deleted.length > 0;
}
