// PUT and GET /v1/programs and /v1/exercises: the phone sends what it built
// offline under its own ids and reads it all back.
import { ChangeID, SessionOverrideID } from "@topset/schema/ids.ts";
import type { ProgramUpload } from "@topset/schema/programSync.ts";
import { CustomExerciseList, ProgramList } from "@topset/schema/syncRoutes.ts";
import { and, eq } from "drizzle-orm";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { changeEvents } from "../src/db/changes.ts";
import { devToken } from "../src/services/auth.ts";
import { userCaller } from "../src/services/caller.ts";
import { newId } from "../src/services/ids.ts";
import { getActiveProgram, getProgram } from "../src/services/programs.ts";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { customExercise, newProgramUpload, seededDays, versionUpload } from "./programUploads.ts";
import { serveApp } from "./serve.ts";
import type { Served } from "./serve.ts";

let database: TestDatabase;
let served: Served;
const athleteId = seededAthleteId(1);
const lifter = userCaller(athleteId);
const auth = { authorization: `Bearer ${devToken(athleteId)}` };
const jsonAuth = { ...auth, "content-type": "application/json" };

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, { id: athleteId, name: "Sam" });
  served = await serveApp(database.deps);
});

afterAll(async () => {
  await served.close();
  await database.drop();
});

const put = async (path: string, body: unknown) =>
  fetch(`${served.url}${path}`, { method: "PUT", headers: jsonAuth, body: JSON.stringify(body) });
const putProgram = async (upload: ProgramUpload) => put(`/v1/programs/${upload.id}`, upload);

async function listed() {
  const response = await fetch(`${served.url}/v1/programs`, { headers: auth });
  return ProgramList.parse(await response.json()).programs;
}

async function change(id: string) {
  const [row] = await database.deps.db
    .select()
    .from(changeEvents)
    .where(and(eq(changeEvents.athleteId, athleteId), eq(changeEvents.id, ChangeID.parse(id))));
  return row;
}

async function active() {
  const found = await getActiveProgram(database.deps, lifter);
  if (found === null) {
    throw new Error("an active program");
  }
  return found;
}

describe("PUT and GET /v1/programs", () => {
  it("stores a program under the phone's ids, logs its line, and takes a resend as a no-op", async () => {
    const upload = newProgramUpload(await seededDays(database.deps, lifter));
    expect((await putProgram(upload)).status).toBe(204);
    expect((await putProgram(upload)).status).toBe(204);
    const record = (await listed()).find((row) => row.program.id === upload.id);
    expect(record?.program).toMatchObject({ status: "inactive", origin: "built", started_on: "2026-12-14" });
    expect(record?.versions.map((version) => version.id)).toEqual([upload.versions[0]?.id]);
    const line = await change(upload.changes[0]?.id ?? "");
    expect(line).toMatchObject({ action: "program.created", undoable: true, actor: { kind: "user" } });
  });

  it("adds an edit as the next version, and an undo marks the change it undid", async () => {
    const days = await seededDays(database.deps, lifter);
    const upload = newProgramUpload(days);
    await putProgram(upload);
    const [first] = upload.versions;
    const second = versionUpload(days.slice(0, 1), 2, first?.id ?? null);
    const [created] = upload.changes;
    if (created === undefined || first === undefined) {
      throw new Error("version 1 and its line");
    }
    const edited = {
      ...created,
      id: newId("chg", ChangeID),
      action: "version.created" as const,
      before_version_id: first.id,
      after_version_id: second.id,
    };
    expect((await putProgram({ ...upload, versions: [second], changes: [edited] })).status).toBe(204);
    const third = versionUpload(days, 3, second.id);
    const undo = { ...edited, id: newId("chg", ChangeID), action: "change.reverted" as const, revert_of: edited.id };
    expect((await putProgram({ ...upload, versions: [third], changes: [undo] })).status).toBe(204);
    const record = (await listed()).find((row) => row.program.id === upload.id);
    expect(record?.program.current_version_id).toBe(third.id);
    expect(record?.versions.map((version) => version.number)).toEqual([1, 2, 3]);
    expect((await change(edited.id))?.revertedBy).toBe(undo.id);
  });
});

describe("PUT /v1/programs: conflicts, the active program and overrides", () => {
  it("refuses a version number stored under another id", async () => {
    const days = await seededDays(database.deps, lifter);
    const upload = newProgramUpload(days);
    await putProgram(upload);
    const clash = versionUpload(days, 1, null);
    const response = await putProgram({ ...upload, versions: [clash], changes: [] });
    expect(response.status).toBe(409);
  });

  it("makes an uploaded active program the only active one", async () => {
    const before = await active();
    const upload = newProgramUpload(await seededDays(database.deps, lifter), "active");
    await putProgram(upload);
    expect((await active()).program.id).toBe(upload.id);
    const old = (await listed()).find((row) => row.program.id === before.program.id);
    expect(old?.program.status).toBe("inactive");
  });

  it("deletes a program: gone from the list and from reads; a second delete answers 404", async () => {
    const upload = newProgramUpload(await seededDays(database.deps, lifter));
    await putProgram(upload);
    const remove = async () => fetch(`${served.url}/v1/programs/${upload.id}`, { method: "DELETE", headers: auth });

    expect((await remove()).status).toBe(204);

    expect((await listed()).some((row) => row.program.id === upload.id)).toBe(false);
    expect(await getProgram(database.deps, lifter, upload.id)).toBeNull();
    expect((await remove()).status).toBe(404);
  });

  it("replaces an override, so an undone one reads back deleted", async () => {
    const upload = newProgramUpload(await seededDays(database.deps, lifter));
    const slot = upload.versions[0]?.days[0]?.prescriptions[0]?.slot_key ?? "";
    const override = {
      id: newId("ovr", SessionOverrideID),
      week: 3,
      day_key: upload.versions[0]?.days[0]?.day_key ?? "",
      changes: [{ op: "skip_exercise" as const, slot_key: slot }],
      proposal_id: null,
      created_at: "2026-12-15T18:00:00.000Z",
      deleted_at: null,
    };
    await putProgram({ ...upload, overrides: [override] });
    const undone = { ...override, deleted_at: "2026-12-15T18:01:00.000Z" };
    await putProgram({ ...upload, versions: [], changes: [], overrides: [undone] });
    const record = (await listed()).find((row) => row.program.id === upload.id);
    expect(record?.overrides.map((row) => [row.id, row.deleted_at])).toEqual([[override.id, undone.deleted_at]]);
  });
});

describe("custom exercises", () => {
  it("refuses a program naming one the server hasn't got, and stores it once the exercise arrives", async () => {
    const exercise = customExercise();
    const upload = newProgramUpload(await seededDays(database.deps, lifter));
    const [version] = upload.versions;
    const day = version?.days[0];
    if (version === undefined || day === undefined) {
      throw new Error("a day");
    }
    const swapped = day.prescriptions.map((item, index) =>
      index === 0 ? { ...item, exercise_id: exercise.id } : item,
    );
    const withCustom = { ...upload, versions: [{ ...version, days: [{ ...day, prescriptions: swapped }] }] };
    const refused = await putProgram(withCustom);
    expect([refused.status, ((await refused.json()) as { error: string }).error]).toEqual([400, "unknown_exercise"]);
    expect((await put(`/v1/exercises/${exercise.id}`, exercise)).status).toBe(204);
    expect((await putProgram(withCustom)).status).toBe(204);
    const response = await fetch(`${served.url}/v1/exercises`, { headers: auth });
    const { exercises } = CustomExerciseList.parse(await response.json());
    expect(exercises.map((row) => [row.id, row.name])).toEqual([[exercise.id, "Belt Squat"]]);
  });

  it("refuses an exercise whose id differs from the path", async () => {
    const exercise = customExercise();
    expect((await put(`/v1/exercises/${customExercise().id}`, exercise)).status).toBe(400);
  });
});
