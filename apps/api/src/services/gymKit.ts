// What a gym saved before the full equipment list really has. The first gym
// screen asked about ten things, so a lifter could never say "rope" or "dip
// bars". Each of those answers stood for more: this fills in the rest.
import { Equipment } from "@topset/schema/vocab.ts";

/** Everything the first gym screen could save. */
const FIRST_LIST: ReadonlySet<Equipment> = new Set<Equipment>([
  "barbell",
  "squat_rack",
  "bench",
  "dumbbell",
  "cable",
  "machine",
  "pullup_bar",
  "smith_machine",
  "kettlebell",
  "band",
]);

/** Kit a typical commercial gym doesn't have, so nobody is assumed to own it. */
const RARE: ReadonlySet<Equipment> = new Set<Equipment>([
  "atlas_stone",
  "axle_bar",
  "cambered_bar",
  "climbing_rope",
  "log_bar",
  "rings",
  "swiss_bar",
  "tire",
  "yoke",
]);

/** Kit that needs one of the first ten: turned off with it. */
const NEEDS: ReadonlyMap<Equipment, Equipment> = new Map<Equipment, Equipment>([
  ["incline_bench", "bench"],
  ["decline_bench", "bench"],
  ["preacher_bench", "bench"],
  ["rope_attachment", "cable"],
  ["plate_loaded_machine", "machine"],
  ["cardio_machine", "machine"],
  ["ez_bar", "barbell"],
  ["trap_bar", "barbell"],
  ["safety_squat_bar", "barbell"],
  ["landmine", "barbell"],
  ["plate", "barbell"],
]);

/** What a home gym's answers cover: a bench that inclines, and the plates that came with the bar. */
const AT_HOME: ReadonlySet<Equipment> = new Set<Equipment>(["incline_bench", "plate", "box"]);

/**
 * The gym's equipment in full. A list with "bodyweight" in it was picked from
 * the full list and stands as it is; one without it gets what its answers
 * stood for, more in a gym with cables or machines than at home.
 */
export function fullKit(equipment: readonly Equipment[]): readonly Equipment[] {
  if (equipment.includes("bodyweight")) {
    return equipment;
  }
  const has = new Set(equipment);
  const commercial = has.has("cable") || has.has("machine");
  const covered = Equipment.options.filter((item) => {
    const needs = NEEDS.get(item);
    if (FIRST_LIST.has(item) || RARE.has(item) || (needs !== undefined && !has.has(needs))) {
      return false;
    }
    return commercial || AT_HOME.has(item);
  });
  return [...new Set<Equipment>([...equipment, ...covered, "bodyweight"])];
}
