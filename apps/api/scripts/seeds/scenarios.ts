// The named seed scenarios `pnpm db:reset --seed <name>` can load.
import type { AthleteID } from "@topset/schema/ids.ts";
import { insertAthlete } from "./build.ts";
import type { Deps } from "../../src/services/caller.ts";
import { seedStalled } from "./stalled.ts";
import { seedWeek3 } from "./week3.ts";

export type Scenario = (deps: Deps, athlete: { id: AthleteID; name: string }) => Promise<void>;

export const SCENARIOS: Readonly<Record<string, Scenario>> = {
  /** An athlete with nothing logged and no program: a fresh sign-up. */
  empty: insertAthlete,
  week3: seedWeek3,
  /** Week 7 of a hypertrophy block in kilograms: a stalled bench, a drifting press, a sore knee. */
  stalled: seedStalled,
};
