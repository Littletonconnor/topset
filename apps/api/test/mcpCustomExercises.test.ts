// The lifter's own exercises reach the AI by name: in search, in the
// exercises resource, in the program and in logged sessions, never as a bare id.
import { EXERCISES_URI } from "@topset/schema/mcp/resources.ts";
import { GetProgramOutput } from "@topset/schema/mcp/readPlan.ts";
import { SearchExercisesOutput } from "@topset/schema/mcp/searchExercises.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { z } from "zod";
import type { Caller } from "../src/services/caller.ts";
import { userCaller } from "../src/services/caller.ts";
import { saveCustomExercise } from "../src/services/customExercises.ts";
import { saveProgram } from "../src/services/programUpload.ts";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { connectAi, okOf } from "./aiConnection.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { mcpAs } from "./mcpClient.ts";
import { customExercise, newProgramUpload, seededDays } from "./programUploads.ts";

let database: TestDatabase;
let claude: Caller;
const athleteId = seededAthleteId(1);
const lifter = userCaller(athleteId);
const beltSquat = customExercise("Belt Squat");
const Contents = z.object({ contents: z.array(z.object({ text: z.string() })) });
const Listed = z.object({ exercises: z.array(z.object({ id: z.string(), name: z.string() })) });

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, { id: athleteId, name: "Sam" });
  await saveCustomExercise(database.deps, lifter, beltSquat);
  const upload = newProgramUpload(await seededDays(database.deps, lifter), "active");
  const [version] = upload.versions;
  const [day, ...rest] = version?.days ?? [];
  if (version === undefined || day === undefined) {
    throw new Error("week3 seeds a program with days");
  }
  const prescriptions = day.prescriptions.map((item, index) =>
    index === 0 ? { ...item, exercise_id: beltSquat.id } : item,
  );
  const days = [{ ...day, prescriptions }, ...rest];
  const refused = await saveProgram(database.deps, lifter, { ...upload, versions: [{ ...version, days }] });
  if (refused !== null) {
    throw new Error(`Saving the program failed: ${refused.error.message}`);
  }
  claude = await connectAi(database.deps, athleteId);
});

afterAll(async () => database.drop());

describe("the lifter's own exercises", () => {
  it("are found by search_exercises, ahead of the catalog", async () => {
    const result = await mcpAs(database.deps, claude).call("search_exercises", { query: "belt squat" });
    const { results } = okOf(result, SearchExercisesOutput);
    expect(results[0]).toMatchObject({ id: beltSquat.id, name: "Belt Squat" });
  });

  it("are listed in the exercises resource", async () => {
    const read = await mcpAs(database.deps, claude).rpc("resources/read", { uri: EXERCISES_URI });
    const { exercises } = Listed.parse(JSON.parse(Contents.parse(read).contents[0]?.text ?? "null"));
    expect(exercises[0]).toEqual({ id: beltSquat.id, name: "Belt Squat" });
    expect(exercises.length).toBeGreaterThan(300);
  });

  it("are named in get_program and get a next target like any other lift", async () => {
    const { days, caveats } = okOf(await mcpAs(database.deps, claude).call("get_program"), GetProgramOutput);
    expect(days[0]?.slots[0]?.exercise).toEqual({ id: beltSquat.id, name: "Belt Squat" });
    expect(days[0]?.slots[0]?.next).not.toBeNull();
    expect(caveats).toEqual([]);
  });
});
