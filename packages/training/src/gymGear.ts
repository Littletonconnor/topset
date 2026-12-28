// What a gym really has. `packages/catalog/equipment.json` lists every piece
// of equipment a lifter can own; this reads a gym's saved list against it and
// says what an exercise needs that the gym lacks.

/** One line of equipment.json, as the rules below read it. */
export interface GearItem {
  readonly id: string;
  /** One of the ten things the first gym screen asked about. */
  readonly asked?: boolean | undefined;
  /** The first gym screen's answer that covered this: a rope came with the cables. */
  readonly with?: string | undefined;
  /** Not in most gyms, so fewer than all ten answers never stand for it. */
  readonly rare?: boolean | undefined;
  /** Assumed in a home gym too. */
  readonly home?: boolean | undefined;
}

/** In a saved list, says the lifter picked it from the full equipment list, so it stands as it is. */
export const PICKED = "bodyweight";

/** "Some machine": an exercise that also names the machine needs only that one. */
const ANY_MACHINE: ReadonlySet<string> = new Set(["machine", "plate_loaded_machine", "cardio_machine"]);

/** Stations with a cable of their own, so a home pulldown tower needs no cable machine. */
const CABLE_STATIONS: ReadonlySet<string> = new Set(["lat_pulldown", "seated_row_station"]);

/**
 * The gym's equipment in full. All ten first answers on is how every gym
 * starts, and means everything on the list until the lifter turns something
 * off. With fewer, each answer stands for what goes with it, more in a gym
 * with cables or machines than at home. A list picked from the full one stands.
 */
export function fullGear(saved: readonly string[], items: readonly GearItem[]): string[] {
  if (saved.includes(PICKED)) {
    return [...saved];
  }
  const has = new Set(saved);
  if (items.every((item) => item.asked !== true || has.has(item.id))) {
    return [...new Set([...saved, ...items.map((item) => item.id), PICKED])];
  }
  const commercial = has.has("cable") || has.has("machine");
  const covered = items.filter(
    (item) =>
      item.asked !== true &&
      item.rare !== true &&
      (item.with === undefined || has.has(item.with)) &&
      (commercial || item.home === true),
  );
  return [...new Set([...saved, ...covered.map((item) => item.id), PICKED])];
}

/** What an exercise needs that the gym lacks: ["rope_attachment"]. */
export function missingGear(needs: readonly string[], owned: ReadonlySet<string>): string[] {
  const named = needs.some((need) => need !== PICKED && !ANY_MACHINE.has(need));
  const ownCable = needs.some((need) => CABLE_STATIONS.has(need));
  return needs.filter(
    (need) =>
      need !== PICKED && !owned.has(need) && !(named && ANY_MACHINE.has(need)) && !(ownCable && need === "cable"),
  );
}
