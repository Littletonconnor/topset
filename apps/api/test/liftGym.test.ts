// A load an AI writes is rounded to what its lift is loaded on: a curl bar and
// a landmine by their own weight, a stack by the steps the lifter's sets show.
import * as program from "@topset/schema/mcp/writeProgram.ts";
import { liftHistory } from "@topset/training/exposures.ts";
import { snapLoad } from "@topset/training/loads.ts";
import type { GymInput } from "@topset/training/types.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { trainingCatalog } from "../src/services/catalog.ts";
import { liftGym } from "../src/services/liftGym.ts";
import { connectAi, okOf } from "./aiConnection.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { mcpAs } from "./mcpClient.ts";
import { PROGRAM_SPEC as SPEC } from "./programSpec.ts";

let database: TestDatabase;
const athleteId = seededAthleteId(1);

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, { id: athleteId, name: "Sam" });
});

afterAll(async () => database.drop());

const slot = (exerciseId: string, loadLb: number) => ({
  exercise_id: exerciseId,
  sets: 3,
  reps: { min: 8, max: 12 },
  target: { kind: "load", load_lb: loadLb },
});

/** One day on the lat pulldown at these loads. */
const session = (localDate: string, loads: number[]) => ({
  local_date: localDate,
  exercises: [
    {
      exercise_id: "lat-pulldown",
      sets: loads.map((loadLb) => ({ type: "working" as const, load_lb: loadLb, reps: 10, rpe: 8 })),
    },
  ],
});

describe("the gym as each lift meets it", () => {
  it("keeps a light load on a curl bar or a landmine, and rounds a straight bar up to its own weight", async () => {
    const day = {
      ...SPEC.days[0],
      prescriptions: [slot("ez-bar-curl", 30), slot("landmine-press", 26), slot("barbell-curl", 30)],
    };
    const mcp = mcpAs(database.deps, await connectAi(database.deps, athleteId));
    const out = okOf(
      await mcp.call("validate_program", { program: { ...SPEC, days: [day] } }),
      program.ValidateProgramOutput,
    );
    expect(out.normalized.loads_snapped.map((load) => [load.from_lb, load.to_lb])).toEqual([
      [26, 25],
      [30, 45],
    ]);
  });

  it("learns a stack's steps from the lifter's sets on that lift, and leaves other lifts on the gym's", () => {
    const gym: GymInput = {
      bar_lb: 45,
      plates_lb: [45, 25, 10, 5, 2.5],
      dumbbells: { min_lb: 5, max_lb: 100, step_lb: 5 },
      machine_step_lb: 5,
    };
    const sessions = [
      session("2026-12-01", [70, 85, 100]),
      session("2026-12-04", [85, 100, 115]),
      session("2026-12-08", [85, 100, 115]),
    ];
    const lifts = liftHistory(sessions, trainingCatalog());
    const near = (exerciseId: string) => snapLoad(105, { loadingType: "cable", gym: liftGym(exerciseId, gym, lifts) });
    expect(near("lat-pulldown")).toBe(100);
    expect(near("cable-curl")).toBe(105);
  });
});
