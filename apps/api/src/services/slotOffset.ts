import type { LiftHistory } from "@topset/training/exposures.ts";
import { appliedOffset, ratingOffset } from "@topset/training/ratingOffset.ts";
import type { SlotContext } from "./programSlots.ts";

const offsets = new WeakMap<LiftHistory, number>();

/**
 * The whole reps the lifter's ratings run easy or hard, from every lift's
 * sessions up to the latest, worked out once per history as the phone does.
 */
export function offsetFor(context: SlotContext): number {
  const known = offsets.get(context.lifts);
  if (known !== undefined) {
    return known;
  }
  const lifts = [...context.lifts.values()];
  const asOf = lifts.flat().reduce((latest, e) => (e.local_date > latest ? e.local_date : latest), "");
  const applied = asOf === "" ? 0 : appliedOffset(ratingOffset({ lifts, experience: context.experience, as_of: asOf }));
  offsets.set(context.lifts, applied);
  return applied;
}

/** What the slot's progression rule gives next, or null for an exercise outside the catalog. */
