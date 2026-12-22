// The lifter's weight unit for the call being answered. Loads stay pounds in the
// database and in every `_lb` field; display strings, which an AI quotes, read
// the unit set here. AsyncLocalStorage keeps each request's unit to itself.
import { AsyncLocalStorage } from "node:async_hooks";
import type { WeightUnit } from "@topset/schema/primitives.ts";
import { useDisplayUnit } from "@topset/training/units.ts";
import { and, eq, isNull } from "drizzle-orm";
import { settings } from "../db/settings.ts";
import type { Caller, Deps } from "./caller.ts";

const current = new AsyncLocalStorage<WeightUnit>();

useDisplayUnit(() => current.getStore() ?? "lb");

/** The unit the lifter reads loads in: their setting, pounds before the phone has sent one. */
export async function lifterUnits(deps: Deps, caller: Caller): Promise<WeightUnit> {
  if (caller.units !== undefined) {
    return caller.units;
  }
  const [row] = await deps.db
    .select({ units: settings.units })
    .from(settings)
    .where(and(eq(settings.athleteId, caller.athleteId), isNull(settings.deletedAt)));
  return row?.units ?? "lb";
}

/** Runs `work` with display strings in the given unit. */
export function inUnits<T>(unit: WeightUnit, work: () => T): T {
  return current.run(unit, work);
}
