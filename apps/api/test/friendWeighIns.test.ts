// The weight friends' levels are worked out from: each lifter's own latest
// weigh-in, and the profile's figure for one who has never stepped on a scale.
import { DataSourceID, MetricID } from "@topset/schema/ids.ts";
import { afterAll, beforeAll, expect, test } from "vitest";
import { metrics } from "../src/db/metrics.ts";
import type { Caller } from "../src/services/caller.ts";
import { latestBodyweight } from "../src/services/bodyweight.ts";
import { loadLifters } from "../src/services/friendLoad.ts";
import { newId } from "../src/services/ids.ts";
import { writeMeta } from "../src/services/rows.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { threeFriends } from "./playedGame.ts";

let database: TestDatabase;

beforeAll(async () => {
  database = await createTestDatabase();
});

afterAll(async () => {
  await database.drop();
});

async function weigh(who: Caller, value: number, at: { day: string; deletedAt?: Date }) {
  await database.deps.db.insert(metrics).values({
    id: newId("met", MetricID),
    ...writeMeta(who, new Date()),
    type: "bodyweight_lb",
    value,
    measuredAt: new Date(`${at.day}T07:00:00Z`),
    localDate: at.day,
    sourceId: newId("src", DataSourceID),
    deletedAt: at.deletedAt ?? null,
  });
}

test("each lifter weighs what their own latest weigh-in says", async () => {
  const { ana, ben, cy } = await threeFriends(database);
  await weigh(ana, 151, { day: "2026-12-20" });
  await weigh(ana, 149, { day: "2026-12-22" });
  await weigh(ana, 300, { day: "2026-12-23", deletedAt: new Date() });
  await weigh(ben, 203, { day: "2026-12-21" });
  const lifters = await loadLifters(database.deps, ana, { friendIds: [ben.athleteId, cy.athleteId] });
  const weights = new Map(lifters.map((lifter) => [lifter.id, lifter.athlete.bodyweight_lb]));
  expect(weights.get(ana.athleteId)).toBe(149);
  expect(weights.get(ben.athleteId)).toBe(203);
  expect(weights.get(cy.athleteId)).not.toBe(203);
  expect(await latestBodyweight(database.deps, ana)).toEqual({ value: 149, date: "2026-12-22" });
});
