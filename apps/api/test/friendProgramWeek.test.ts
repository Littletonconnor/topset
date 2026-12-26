// The week friends on the same program share: each friend's own week of it, as
// far as they share it. A stranger on the same program and a friend who left
// never show.
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { joinSharedProgram, leaveProgramFriends } from "../src/services/friendPrograms.ts";
import { putFriendSharing, removeFriend } from "../src/services/friendships.ts";
import { saveProgram } from "../src/services/programUpload.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { programWorld } from "./friendProgramWorld.ts";
import { newProgramUpload, seededDays } from "./programUploads.ts";

let database: TestDatabase;
const deps = () => database.deps;
const { lifter, running, pair, together } = programWorld(deps);
const ALL = { days: true, workouts: true, strength: true, weights: true };

beforeAll(async () => {
  database = await createTestDatabase();
});

afterAll(async () => database.drop());

describe("the week together", () => {
  it("shows the friend's own week with each workout done, its lifts and top sets", async () => {
    const { ana, ben } = await pair();
    const week = await together(ana);
    expect(week?.program_id).toBe(await running(ana));
    const [friend] = week?.partners ?? [];
    expect(friend).toMatchObject({
      athlete_id: ben.athleteId,
      display_name: "Ben",
      shares_days: true,
      starts_on: null,
    });
    expect(friend?.week).toBe(3);
    expect(friend?.done.length).toBeGreaterThan(0);
    expect(friend?.days.map((day) => day.day_key)).toEqual(
      expect.arrayContaining(friend?.done.map((d) => d.day_key) ?? []),
    );
    expect(friend?.done.flatMap((d) => d.lifts).some((lift) => lift.top_set !== null)).toBe(true);
  });

  it("follows what the friend shares", async () => {
    const { ana, ben } = await pair();
    await putFriendSharing(deps(), ben, { ...ALL, weights: false });
    const [noWeights] = (await together(ana))?.partners ?? [];
    expect(noWeights?.done.flatMap((d) => d.lifts).length).toBeGreaterThan(0);
    expect(noWeights?.done.flatMap((d) => d.lifts).every((lift) => lift.top_set === null)).toBe(true);
    await putFriendSharing(deps(), ben, { ...ALL, strength: false });
    const [noStrength] = (await together(ana))?.partners ?? [];
    expect(noStrength?.done.flatMap((d) => d.lifts)).toEqual([]);
    await putFriendSharing(deps(), ben, { ...ALL, days: false });
    expect((await together(ana))?.partners[0]).toMatchObject({ shares_days: false, done: [] });
  });

  it("never names someone who isn't the reader's friend", async () => {
    const { ana, ben, code } = await pair();
    const cal = await lifter("Cal");
    expect(await joinSharedProgram(deps(), cal, { code, programId: await running(cal) })).toBeNull();
    expect((await together(ana))?.partners.map((p) => p.display_name)).toEqual(["Ben"]);
    expect((await together(ben))?.partners.map((p) => p.display_name).toSorted()).toEqual(["Ana", "Cal"]);
  });

  it("ends when a friend stops sharing, starts another program or is removed", async () => {
    const first = await pair();
    await leaveProgramFriends(deps(), first.ben, await running(first.ben));
    expect(await together(first.ana)).toBeNull();
    const second = await pair();
    const other = newProgramUpload(await seededDays(deps(), second.ben), "active");
    expect(await saveProgram(deps(), second.ben, other)).toBeNull();
    expect(await together(second.ana)).toBeNull();
    const third = await pair();
    await removeFriend(deps(), third.ana, third.ben.athleteId);
    expect(await together(third.ana)).toBeNull();
  });
});
