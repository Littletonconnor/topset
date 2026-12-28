// Bringing the workouts a lifter already does into Topset: nothing about the
// gym's list or the catalog refuses them.
import * as program from "@topset/schema/mcp/writeProgram.ts";
import type { Equipment } from "@topset/schema/equipment.ts";
import { ExerciseID } from "@topset/schema/ids.ts";
import { SearchExercisesOutput } from "@topset/schema/mcp/searchExercises.ts";
import { eq } from "drizzle-orm";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { gyms } from "../src/db/settings.ts";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { connectAi, okOf, write } from "./aiConnection.ts";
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

const client = async () => mcpAs(database.deps, await connectAi(database.deps, athleteId));

const withLifts = (ids: readonly string[]) => ({
  ...SPEC,
  days: [
    {
      ...SPEC.days[0],
      prescriptions: ids.map((id) => ({
        exercise_id: id,
        sets: 3,
        reps: { min: 8, max: 12 },
        target: { kind: "rpe" },
      })),
    },
  ],
});
const FIRST_SCREEN = ["barbell", "bench", "cable", "dumbbell", "machine", "pullup_bar", "squat_rack"] as const;

const setKit = async (equipment: readonly Equipment[]) =>
  database.deps.db
    .update(gyms)
    .set({ equipment: [...equipment] })
    .where(eq(gyms.athleteId, athleteId));

describe("the lifter's own workouts", () => {
  it("fit a gym saved before the full equipment list", async () => {
    await setKit(FIRST_SCREEN);
    const lifts = ["incline-dumbbell-curl", "triceps-rope-pushdown", "pendulum-squat", "weighted-chest-dip"];
    const out = okOf(
      await (await client()).call("validate_program", { program: withLifts(lifts) }),
      program.ValidateProgramOutput,
    );
    expect(out.valid).toBe(true);
    expect(out.warnings.map((warning) => warning.code)).not.toContain("missing_equipment");
  });

  it("are only warned about when the gym really lacks something", async () => {
    await setKit(["bodyweight", ...FIRST_SCREEN]);
    const out = okOf(
      await (await client()).call("validate_program", { program: withLifts(["yoke-carry", "back-squat"]) }),
      program.ValidateProgramOutput,
    );
    expect(out.errors.map((error) => error.code)).not.toContain("missing_equipment");
    expect(out.warnings).toContainEqual({
      code: "missing_equipment",
      path: "days[0].prescriptions[0]",
      message: "Yoke Carry needs yoke, which your gym doesn't list.",
    });
  });

  it("can name an exercise the AI just added, and send it for review", async () => {
    const mcp = await client();
    const added = okOf(
      await mcp.call("add_exercise", {
        name: "Garage Lever Row",
        movement_pattern: "horizontal_pull",
        primary_muscles: ["upper_back"],
        equipment: ["plate_loaded_machine"],
        loading_type: "machine",
        mechanic: "compound",
        laterality: "bilateral",
        tracking: "weight_reps",
        ...write(),
      }),
      program.AddExerciseOutput,
    );
    const sent = okOf(
      await mcp.call("propose_program", { program: withLifts([added.exercise.id]), ...write() }),
      program.ProposeProgramOutput,
    );
    expect(sent.status).toBe("pending");
  });
});

describe("lifts taken out of the gym", () => {
  it("are warned about in a program, and left out of a search", async () => {
    await setKit(FIRST_SCREEN);
    const removed = [ExerciseID.parse("back-squat")];
    await database.deps.db.update(gyms).set({ removedExercises: removed }).where(eq(gyms.athleteId, athleteId));
    const mcp = await client();
    const out = okOf(
      await mcp.call("validate_program", { program: withLifts(["back-squat", "front-squat"]) }),
      program.ValidateProgramOutput,
    );
    expect(out.valid).toBe(true);
    expect(out.warnings).toContainEqual({
      code: "removed_exercise",
      path: "days[0].prescriptions[0]",
      message: "Back Squat isn't in your gym; you took it out.",
    });
    expect(out.fit.rows).toContainEqual(expect.objectContaining({ check: "kit", fix: "Swap Back Squat" }));

    const search = async (input: object) =>
      okOf(await mcp.call("search_exercises", { query: "back squat", ...input }), SearchExercisesOutput);
    const found = await search({});
    expect(found.results.map((row) => row.id)).not.toContain("back-squat");
    expect(found.caveats.join(" ")).toContain("out of their gym");
    const all = await search({ available_only: false });
    expect(all.results.map((row) => row.id)).toContain("back-squat");
    await database.deps.db.update(gyms).set({ removedExercises: [] }).where(eq(gyms.athleteId, athleteId));
  });
});
