// What the app keeps for a lifter: a new phone reads all of it back, an old
// one reads only what changed, and no lifter reaches another's.
import { afterAll, beforeEach, describe, expect, it } from "vitest";
import { KEPT_FILE_MAX_BYTES } from "@topset/schema/kept.ts";
import { keptFiles } from "../src/db/kept.ts";
import type { Deps } from "../src/services/caller.ts";
import { userCaller } from "../src/services/caller.ts";
import { deleteTrainingData } from "../src/services/deleteAccount.ts";
import { isFailure } from "../src/services/failures.ts";
import { KEPT_SPACE_BYTES, getKept, getKeptFile, putKeptFile, putKeptItems } from "../src/services/kept.ts";
import { listMetrics, saveMetrics } from "../src/services/metrics.ts";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";

const ana = userCaller(seededAthleteId(1));
const ben = userCaller(seededAthleteId(2));
const databases: TestDatabase[] = [];
let database: TestDatabase;

const base64 = (text: string): string => Buffer.from(text).toString("base64");
const PHOTO = { key: "avatar", bytes_base64: base64("a photo") };
const ROUTE = { key: "route/ses_1/run", bytes_base64: base64("4076640 -7397430") };
const later = (minutes: number): Deps => ({
  ...database.deps,
  now: () => new Date(database.deps.now().getTime() + minutes * 60_000),
});

beforeEach(async () => {
  database = await createTestDatabase();
  databases.push(database);
  await seedWeek3(database.deps, { id: ana.athleteId, name: "Ana" });
  await seedWeek3(database.deps, { id: ben.athleteId, name: "Ben" });
});

afterAll(async () => {
  await Promise.all(databases.map(async (each) => each.drop()));
});

describe("kept values", () => {
  it("come back whole on a new phone, without the ones taken away", async () => {
    await putKeptItems(database.deps, ana, {
      items: [
        { key: "weight.goal", value: "gain" },
        { key: "sore.lifts", value: "[]" },
      ],
    });
    await putKeptItems(database.deps, ana, { items: [{ key: "sore.lifts", value: null }] });
    expect((await getKept(database.deps, ana, null)).items).toEqual([{ key: "weight.goal", value: "gain" }]);
  });

  it("tell a phone that read before only what changed since, what was taken away included", async () => {
    await putKeptItems(database.deps, ana, {
      items: [
        { key: "weight.goal", value: "gain" },
        { key: "sore.lifts", value: "[]" },
      ],
    });
    const read = await getKept(later(10), ana, null);
    await putKeptItems(later(20), ana, { items: [{ key: "sore.lifts", value: null }] });
    expect((await getKept(later(30), ana, new Date(read.as_of))).items).toEqual([{ key: "sore.lifts", value: null }]);
  });

  it("keep the last of two values for one key", async () => {
    await putKeptItems(database.deps, ana, {
      items: [
        { key: "maxDay.run", value: "one" },
        { key: "maxDay.run", value: "two" },
      ],
    });
    expect((await getKept(database.deps, ana, null)).items).toEqual([{ key: "maxDay.run", value: "two" }]);
  });
});

describe("kept files", () => {
  it("come back byte for byte, and are gone once deleted", async () => {
    await putKeptFile(database.deps, ana, PHOTO);
    expect(await getKeptFile(database.deps, ana, PHOTO.key)).toEqual(PHOTO);
    await putKeptFile(later(5), ana, { key: PHOTO.key, bytes_base64: null });
    expect(isFailure(await getKeptFile(database.deps, ana, PHOTO.key))).toBe(true);
    expect((await getKept(database.deps, ana, null)).files).toEqual([]);
    expect((await getKept(database.deps, ana, database.deps.now())).files).toEqual([{ key: PHOTO.key, version: null }]);
  });

  it("are refused when one is too large, or when the lifter's space is full", async () => {
    const large = Buffer.alloc(KEPT_FILE_MAX_BYTES + 1).toString("base64");
    expect(isFailure(await putKeptFile(database.deps, ana, { key: "avatar", bytes_base64: large }))).toBe(true);
    await putKeptFile(database.deps, ana, PHOTO);
    await database.deps.db.update(keptFiles).set({ size: KEPT_SPACE_BYTES });
    expect(isFailure(await putKeptFile(database.deps, ana, ROUTE))).toBe(true);
    // Replacing the file that fills it still fits, and so does deleting.
    expect(await putKeptFile(database.deps, ana, PHOTO)).toBeNull();
  });

  it("refuse a progress photo from an older app, and let it delete one", async () => {
    const key = "photo/2026-12-14-A.jpg";
    expect(isFailure(await putKeptFile(database.deps, ana, { ...PHOTO, key }))).toBe(true);
    expect(await putKeptFile(database.deps, ana, { key, bytes_base64: null })).toBeNull();
    expect((await getKept(database.deps, ana, database.deps.now())).files).toEqual([]);
  });

  it("lose the routes but not the profile photo with Delete all data", async () => {
    await putKeptFile(database.deps, ana, PHOTO);
    await putKeptFile(database.deps, ana, ROUTE);
    await putKeptFile(database.deps, ben, ROUTE);
    await putKeptItems(database.deps, ana, { items: [{ key: "weight.goal", value: "gain" }] });
    await deleteTrainingData(database.deps, ana);
    const kept = await getKept(database.deps, ana, null);
    expect(kept.items).toEqual([]);
    expect(kept.files.map(({ key }) => key)).toEqual([PHOTO.key]);
    expect((await getKept(database.deps, ben, null)).files).toHaveLength(1);
  });
});

describe("another lifter", () => {
  it("never sees, replaces or deletes what is kept, even under the same key", async () => {
    await putKeptItems(database.deps, ana, { items: [{ key: "weight.goal", value: "ana" }] });
    await putKeptFile(database.deps, ana, PHOTO);
    expect(await getKept(database.deps, ben, null)).toMatchObject({ items: [], files: [] });
    expect(isFailure(await getKeptFile(database.deps, ben, PHOTO.key))).toBe(true);
    await putKeptItems(database.deps, ben, { items: [{ key: "weight.goal", value: null }] });
    await putKeptFile(database.deps, ben, { key: PHOTO.key, bytes_base64: null });
    expect((await getKept(database.deps, ana, null)).items).toEqual([{ key: "weight.goal", value: "ana" }]);
    expect(await getKeptFile(database.deps, ana, PHOTO.key)).toEqual(PHOTO);
  });
});

describe("listMetrics", () => {
  const weighIn = {
    type: "bodyweight_lb" as const,
    value: 181.2,
    measured_at: "2026-11-02T07:00:00.000Z",
    local_date: "2026-11-02",
    external_id: "bodyweight_lb:2026-11-02",
  };

  it("gives back what the lifter typed and what Health sent, and leaves out what was deleted", async () => {
    const before = (await listMetrics(database.deps, ana)).metrics.length;
    await saveMetrics(database.deps, ana, { provider: "manual", metrics: [weighIn] });
    const typed = { ...weighIn, provider: "manual" };
    const { metrics } = await listMetrics(database.deps, ana);
    expect(metrics).toHaveLength(before + 1);
    expect(metrics).toContainEqual(typed);
    expect((await listMetrics(database.deps, ben)).metrics).not.toContainEqual(typed);
    await saveMetrics(database.deps, ana, { provider: "manual", metrics: [{ ...weighIn, deleted: true }] });
    expect((await listMetrics(database.deps, ana)).metrics).toHaveLength(before);
  });
});
