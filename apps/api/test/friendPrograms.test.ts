// The same program with a friend: the link carries the plan and never the
// sender's weights, it stops with its sender, and starting from it makes the
// two friends.
import type { ProgramUpload } from "@topset/schema/programSync.ts";
import { ExerciseID, ProgramID } from "@topset/schema/ids.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { saveCustomExercise } from "../src/services/customExercises.ts";
import { deleteProgram } from "../src/services/deleteProgram.ts";
import { isFailure } from "../src/services/failures.ts";
import { getFriendLink } from "../src/services/friendLinks.ts";
import {
  getSharedProgram,
  joinSharedProgram,
  leaveProgramFriends,
  putProgramLink,
} from "../src/services/friendPrograms.ts";
import { blockFriend } from "../src/services/friendBlocking.ts";
import { friendIdsOf } from "../src/services/friendships.ts";
import { newId } from "../src/services/ids.ts";
import { saveProgram } from "../src/services/programUpload.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { ok, programWorld } from "./friendProgramWorld.ts";
import { customExercise, newProgramUpload, seededDays } from "./programUploads.ts";

let database: TestDatabase;
const deps = () => database.deps;
const { lifter, running, send, pair, together } = programWorld(deps);

beforeAll(async () => {
  database = await createTestDatabase();
});

afterAll(async () => database.drop());

describe("a program's link", () => {
  it("opens the whole plan with the sender's weights, maxes and notes left out", async () => {
    const [ana, ben] = [await lifter("Ana"), await lifter("Ben")];
    const days = await seededDays(deps(), ben);
    const [day] = days;
    const [slot] = day?.prescriptions ?? [];
    if (day === undefined || slot === undefined) {
      throw new Error("week3 seeds days");
    }
    const mine = customExercise("Ben's Sled");
    await saveCustomExercise(deps(), ben, mine);
    const upload: ProgramUpload = newProgramUpload([
      {
        ...day,
        prescriptions: [
          { ...slot, target: { kind: "load", load_lb: 315 }, rpe: null, step_lb: 10, note: "Left knee sore" },
          { ...slot, slot_key: `${day.day_key}.8`, target: { kind: "pct_e1rm", pct: 80, max_lb: 405 } },
          { ...slot, slot_key: `${day.day_key}.9`, target: { kind: "bodyweight", added_lb: 45 } },
          { ...slot, slot_key: `${day.day_key}.10`, exercise_id: ExerciseID.parse(mine.id), target: { kind: "rpe" } },
        ],
      },
    ]);
    expect(await saveProgram(deps(), ben, upload)).toBeNull();
    const shared = ok(await getSharedProgram(deps(), ana, await send(ben, upload.id)));
    expect(shared).toMatchObject({ display_name: "Ben", name: upload.name, own_program_id: null, full: false });
    expect(shared.days[0]?.prescriptions).toMatchObject([
      { target: { kind: "rpe" }, rpe: { min: 8, max: 8 }, step_lb: null, note: null },
      { target: { kind: "pct_e1rm", pct: 80, max_lb: null } },
      { target: { kind: "bodyweight", added_lb: null } },
      { target: { kind: "rpe" } },
    ]);
    expect(shared.exercises).toEqual([mine]);
    // The weights as numbers of their own: a random id can hold the same digits.
    expect(JSON.stringify(shared)).not.toMatch(/:(?:315|405)[,}]|knee/);
  });

  it("stops with the sender, or once the program is deleted", async () => {
    const [ana, ben] = [await lifter("Ana"), await lifter("Ben")];
    const programId = await running(ben);
    const code = await send(ben);
    await leaveProgramFriends(deps(), ben, programId);
    expect(isFailure(await getSharedProgram(deps(), ana, code))).toBe(true);
    const again = await send(ben);
    ok(await getSharedProgram(deps(), ana, again));
    await deleteProgram(deps(), ben, programId);
    expect(isFailure(await getSharedProgram(deps(), ana, again))).toBe(true);
  });
});

describe("who a program's link works for", () => {
  it("belongs to whoever made it, and can't be taken over", async () => {
    const [ana, ben] = [await lifter("Ana"), await lifter("Ben")];
    const code = await send(ben);
    expect(await putProgramLink(deps(), ben, { programId: await running(ben), code })).toBeNull();
    expect(await putProgramLink(deps(), ana, { programId: await running(ana), code })).toMatchObject({
      error: { code: "not_allowed" },
    });
    expect(ok(await getSharedProgram(deps(), ana, code)).display_name).toBe("Ben");
  });

  it("can't take the code of someone's friend link", async () => {
    const [ana, ben] = [await lifter("Ana"), await lifter("Ben")];
    const { code } = await getFriendLink(deps(), ben);
    expect(await putProgramLink(deps(), ana, { programId: await running(ana), code })).toMatchObject({
      error: { code: "not_allowed" },
    });
  });

  it("is hidden from someone the sender blocked", async () => {
    const [ana, ben] = [await lifter("Ana"), await lifter("Ben")];
    const code = await send(ben);
    await blockFriend(deps(), ben, ana.athleteId);
    expect(isFailure(await getSharedProgram(deps(), ana, code))).toBe(true);
    expect(await joinSharedProgram(deps(), ana, { code, programId: await running(ana) })).toMatchObject({
      error: { code: "not_found" },
    });
  });
});

describe("starting from a link", () => {
  it("makes the two friends, and the link then names the reader's own copy", async () => {
    const { ana, ben, code } = await pair();
    expect(await friendIdsOf(deps(), ana)).toEqual([ben.athleteId]);
    expect(await friendIdsOf(deps(), ben)).toEqual([ana.athleteId]);
    expect(ok(await getSharedProgram(deps(), ana, code)).own_program_id).toBe(await running(ana));
    expect(await joinSharedProgram(deps(), ana, { code, programId: await running(ana) })).toBeNull();
    expect((await together(ana))?.partners).toHaveLength(1);
  });

  it("refuses the sender's own link", async () => {
    const ben = await lifter("Ben");
    const code = await send(ben);
    expect(await joinSharedProgram(deps(), ben, { code, programId: newId("prg", ProgramID) })).toMatchObject({
      error: { code: "not_allowed" },
    });
  });

  it("holds four people, and makes room when one deletes their copy", async () => {
    const { ana, code } = await pair();
    const [cal, dee, eve] = [await lifter("Cal"), await lifter("Dee"), await lifter("Eve")];
    expect(await joinSharedProgram(deps(), cal, { code, programId: await running(cal) })).toBeNull();
    expect(await joinSharedProgram(deps(), dee, { code, programId: await running(dee) })).toBeNull();
    const join = { code, programId: await running(eve) };
    expect(ok(await getSharedProgram(deps(), eve, code)).full).toBe(true);
    expect(await joinSharedProgram(deps(), eve, join)).toMatchObject({ error: { code: "not_allowed" } });
    expect(await friendIdsOf(deps(), eve)).toEqual([]);
    await deleteProgram(deps(), ana, await running(ana));
    expect(await joinSharedProgram(deps(), eve, join)).toBeNull();
  });
});
