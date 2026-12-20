// Runs the edge-case lifters with every call into the training math recorded,
// and gathers the calls into one document in the shapes the shared fixtures
// use. writeSimLifters.ts writes it to apps/ios/build/sim-lifters.json, never
// committed, and the Swift port replays it.
import type { CalibrationExercise } from "../src/calibration/types.ts";
import { DEFAULT_STEPS } from "../src/types.ts";
import type { GymInput, StepsInput } from "../src/types.ts";
import { useDisplayUnit } from "../src/units.ts";
import { perLog } from "./simChecks.ts";
import type { Finding } from "./simChecks.ts";
import { edgeLifters } from "./simEdgeLifters.ts";
import { KG_GYM, KG_STEPS, LB_GYM, exercise, hotelGym } from "./simProgram.ts";
import { recording } from "./simRecord.ts";
import type { Recording } from "./simRecord.ts";
import { WEEKS, simulateYear } from "./simYear.ts";

export const EDGE_SEED = 20_261_220;

const GYMS: Readonly<Record<string, GymInput>> = {
  lb: LB_GYM,
  kg: KG_GYM,
  "hotel-lb": hotelGym(LB_GYM),
  "hotel-kg": hotelGym(KG_GYM),
};

const STEPS: Readonly<Record<string, StepsInput>> = { lb: DEFAULT_STEPS, kg: KG_STEPS };

/** The name a table gives a value, found by its shape. */
function namer<T>(table: Readonly<Record<string, T>>, what: string): (value: T) => string {
  const byShape = new Map(Object.entries(table).map(([name, value]) => [JSON.stringify(value), name]));
  return (value) => {
    const name = byShape.get(JSON.stringify(value));
    if (name === undefined) {
      throw new Error(`The simulation used ${what} that sim-lifters.json does not name.`);
    }
    return name;
  };
}

const NAMES = { gym: namer(GYMS, "a gym"), steps: namer(STEPS, "load steps") };

const KINDS = ["next_target", "set_to_set", "layoff", "off_day", "warmups", "calibration"] as const;

/** The catalog entries calibration reads, for every lift the lifters trained. */
function exercisesFor(recordings: readonly Recording[]): Record<string, CalibrationExercise> {
  const ids = new Set(recordings.flatMap((r) => Object.keys(r.sessions)));
  const out: Record<string, CalibrationExercise> = {};
  for (const id of [...ids].toSorted()) {
    const ex = exercise(id);
    if (ex !== undefined) {
      const { loading_type, tracking, mechanic, movement_pattern } = ex;
      out[id] = { id, loading_type, tracking, mechanic, movement_pattern };
    }
  }
  return out;
}

export interface EdgeRun {
  readonly document: Record<string, unknown>;
  readonly findings: readonly Finding[];
}

export function runEdgeLifters(): EdgeRun {
  const recordings: Recording[] = [];
  const findings: Finding[] = [];
  const lifters: unknown[] = [];
  const before = useDisplayUnit(() => "lb");
  try {
    for (const [index, { persona, about }] of edgeLifters().entries()) {
      useDisplayUnit(() => persona.unit);
      const made = recording(persona.id, NAMES, () => {
        const year = simulateYear(persona, EDGE_SEED, index);
        findings.push(...perLog(year));
      });
      recordings.push(made);
      lifters.push({ id: persona.id, about, unit: persona.unit, sessions: made.sessions });
    }
  } finally {
    useDisplayUnit(before);
  }
  const document: Record<string, unknown> = {
    about:
      "Written by the simulation, not by hand: edge-case lifters (test/simEdgeLifters.ts) train a year, and every call the app's order makes into the training math is recorded with TypeScript's answer. The Swift port must give the same answer to each. It is written fresh before every Swift test run (scripts/xcode.sh, scripts/linux.sh), so a change to the math that Swift doesn't match fails there. A next_target case's history is its lifter's first `sessions` sessions of `lift`, newest first; a calibration case's histories are each lift's first `sessions[id]`. Only breaks of 3 weeks or more, and only first sets that could earn a lighter day, are recorded; a call already recorded for a lifter is not repeated. Loads are pounds; gyms and load steps are named in `gyms` and `steps`.",
    seed: EDGE_SEED,
    weeks: WEEKS,
    gyms: GYMS,
    steps: STEPS,
    exercises: exercisesFor(recordings),
    lifters,
  };
  for (const kind of KINDS) {
    document[kind] = recordings.flatMap((r) => r[kind]);
  }
  return { document, findings };
}
