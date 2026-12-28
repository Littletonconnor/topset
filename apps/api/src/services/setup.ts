// The athlete's settings and default gym. Both have defaults, so reads work
// before the app has synced either; the caller is told when a default stood in.
import { and, eq, isNull } from "drizzle-orm";
import type { Gym, Settings } from "@topset/schema/athlete.ts";
import type { ExerciseID } from "@topset/schema/ids.ts";
import { gyms, settings } from "../db/settings.ts";
import type { Caller, Deps } from "./caller.ts";
import { fullKit } from "./gymKit.ts";

export type GymSetup = Pick<Gym, "name" | "bar_lb" | "plates_lb" | "dumbbells" | "machine_step_lb" | "equipment"> & {
  readonly own_equipment: string[];
  /** Lifts the lifter took out of their gym. */
  readonly removed_exercises: readonly ExerciseID[];
};
export type SettingsSetup = Pick<
  Settings,
  "rest_compound_s" | "rest_accessory_s" | "rpe_prompt" | "default_progression" | "steps_lb" | "units"
>;

/** Every piece of equipment and a typical gym's plates, used until the lifter's own gym arrives. */
export const DEFAULT_GYM: GymSetup = {
  name: "Standard commercial gym",
  bar_lb: 45,
  plates_lb: [45, 35, 25, 10, 5, 2.5],
  dumbbells: { min_lb: 5, max_lb: 100, step_lb: 5 },
  machine_step_lb: 5,
  equipment: [
    ...fullKit([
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
    ]),
  ],
  own_equipment: [],
  removed_exercises: [],
};

export const DEFAULT_SETTINGS: SettingsSetup = {
  rest_compound_s: 150,
  rest_accessory_s: 90,
  rpe_prompt: "working",
  default_progression: { kind: "double", miss_limit: 2, miss_action: "hold" },
  steps_lb: { barbell: 5, dumbbell: 5, machine: 5, cable: 5 },
  units: "lb",
};

export interface Setup {
  readonly gym: GymSetup;
  readonly settings: SettingsSetup;
  /** Which of the two are defaults rather than the lifter's own. */
  readonly defaulted: readonly ("gym" | "settings")[];
}

export async function getSetup(deps: Deps, caller: Caller): Promise<Setup> {
  const [gymRows, settingsRows] = await Promise.all([
    deps.db
      .select()
      .from(gyms)
      .where(and(eq(gyms.athleteId, caller.athleteId), eq(gyms.isDefault, true), isNull(gyms.deletedAt))),
    deps.db
      .select()
      .from(settings)
      .where(and(eq(settings.athleteId, caller.athleteId), isNull(settings.deletedAt))),
  ]);
  const gym = gymRows[0];
  const row = settingsRows[0];
  const defaulted: ("gym" | "settings")[] = [];
  if (gym === undefined) {
    defaulted.push("gym");
  }
  if (row === undefined) {
    defaulted.push("settings");
  }
  return {
    gym:
      gym === undefined
        ? DEFAULT_GYM
        : {
            name: gym.name,
            bar_lb: gym.barLb,
            plates_lb: gym.platesLb,
            dumbbells: gym.dumbbells,
            machine_step_lb: gym.machineStepLb,
            equipment: [...fullKit(gym.equipment)],
            own_equipment: gym.ownEquipment,
            removed_exercises: gym.removedExercises,
          },
    settings:
      row === undefined
        ? DEFAULT_SETTINGS
        : {
            rest_compound_s: row.restCompoundS,
            rest_accessory_s: row.restAccessoryS,
            rpe_prompt: row.rpePrompt,
            default_progression: row.defaultProgression,
            steps_lb: row.stepsLb,
            units: row.units,
          },
    defaulted,
  };
}

export function setupCaveats(setup: Setup): string[] {
  const caveats: string[] = [];
  if (setup.defaulted.includes("gym")) {
    caveats.push("No gym set up yet; all equipment is on, with a standard commercial gym's plates.");
  }
  if (setup.defaulted.includes("settings")) {
    caveats.push("Settings not synced yet; defaults shown.");
  }
  return caveats;
}
