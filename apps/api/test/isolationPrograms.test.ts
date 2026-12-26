// One athlete can never read or write another's programs or custom
// exercises. Ana and Ben are seeded identically, so they share program ids.
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { userCaller } from "../src/services/caller.ts";
import {
  deleteCustomExercise,
  exerciseNames,
  listCustomExercises,
  saveCustomExercise,
} from "../src/services/customExercises.ts";
import { getSharedProgram, leaveProgramFriends, putProgramLink } from "../src/services/friendPrograms.ts";
import { listPrograms } from "../src/services/programList.ts";
import { getActiveProgram } from "../src/services/programs.ts";
import { saveProgram } from "../src/services/programUpload.ts";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { customExercise, newProgramUpload, seededDays } from "./programUploads.ts";

let database: TestDatabase;
const ana = userCaller(seededAthleteId(1));
const ben = userCaller(seededAthleteId(2));

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, { id: ana.athleteId, name: "Ana" });
  await seedWeek3(database.deps, { id: ben.athleteId, name: "Ben" });
});

afterAll(async () => database.drop());

describe("programs and custom exercises", () => {
  it("lists only the caller's programs and exercises, and stores a shared id as the caller's own", async () => {
    const upload = newProgramUpload(await seededDays(database.deps, ana));
    const exercise = customExercise("Ana's Press");
    expect(await saveProgram(database.deps, ana, upload)).toBeNull();
    await saveCustomExercise(database.deps, ana, exercise);
    expect((await listPrograms(database.deps, ben)).map((row) => row.program.id)).not.toContain(upload.id);
    expect(await listCustomExercises(database.deps, ben)).toEqual([]);
    expect((await exerciseNames(database.deps, ben, [exercise.id])).get(exercise.id)).toBe(exercise.id);
    expect(await saveProgram(database.deps, ben, { ...upload, name: "Ben's copy" })).toBeNull();
    const anas = (await listPrograms(database.deps, ana)).find((row) => row.program.id === upload.id);
    expect(anas?.program.name).toBe("Phone Upper Lower");
  });

  it("refuses a program that names another athlete's custom exercise", async () => {
    const exercise = customExercise("Ana's Row");
    await saveCustomExercise(database.deps, ana, exercise);
    const upload = newProgramUpload(await seededDays(database.deps, ben));
    const [version] = upload.versions;
    const [day] = version?.days ?? [];
    if (version === undefined || day === undefined) {
      throw new Error("a day");
    }
    const prescriptions = day.prescriptions.map((item) => ({ ...item, exercise_id: exercise.id }));
    const named = { ...upload, versions: [{ ...version, days: [{ ...day, prescriptions }] }] };
    expect(await saveProgram(database.deps, ben, named)).toMatchObject({ error: { code: "unknown_exercise" } });
  });

  it("deletes only the caller's own exercise, which then leaves the list but keeps its name", async () => {
    const exercise = customExercise("Ana's Curl");
    await saveCustomExercise(database.deps, ana, exercise);
    expect(await deleteCustomExercise(database.deps, ben, exercise.id)).toBe(false);
    expect(await deleteCustomExercise(database.deps, ana, exercise.id)).toBe(true);
    expect(await deleteCustomExercise(database.deps, ana, exercise.id)).toBe(false);
    expect((await listCustomExercises(database.deps, ana)).map((row) => row.id)).not.toContain(exercise.id);
    expect((await exerciseNames(database.deps, ana, [exercise.id])).get(exercise.id)).toBe("Ana's Curl");
  });

  it("links a shared program id to the caller's own copy, and stops only their own links", async () => {
    // Ana and Ben hold the same seeded program id, so a link by that id must read its sender's row.
    const found = await getActiveProgram(database.deps, ana);
    const programId = found?.program.id;
    if (programId === undefined) {
      throw new Error("week3 seeds an active program");
    }
    expect(await putProgramLink(database.deps, ana, { programId, code: "ANAANAANA1" })).toBeNull();
    expect(await putProgramLink(database.deps, ben, { programId, code: "BENBENBEN1" })).toBeNull();
    await leaveProgramFriends(database.deps, ben, programId);
    expect(await getSharedProgram(database.deps, ben, "ANAANAANA1")).toMatchObject({
      display_name: "Ana",
      own_program_id: null,
    });
    expect(await getSharedProgram(database.deps, ana, "BENBENBEN1")).toMatchObject({ error: { code: "not_found" } });
  });
});
