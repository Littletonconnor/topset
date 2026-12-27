// Strength beyond the lifts with levels: how much stronger friends got on
// every other weighted lift, only for people who trained it 12 weeks ago too.
import { FriendsTab } from "@topset/schema/friendsTab.ts";
import { AthleteID } from "@topset/schema/ids.ts";
import { afterAll, beforeAll, expect, it } from "vitest";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { userCaller } from "../src/services/caller.ts";
import { isFailure } from "../src/services/failures.ts";
import { acceptFriendInvite, getFriendLink } from "../src/services/friendLinks.ts";
import { friendsTab } from "../src/services/friendReads.ts";
import { putFriendSharing } from "../src/services/friendships.ts";
import { newId } from "../src/services/ids.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";

let database: TestDatabase;

beforeAll(async () => {
  database = await createTestDatabase();
});

afterAll(async () => {
  await database.drop();
});

/** Ana has trained for two weeks, Ben since the summer. */
async function pair() {
  const [ana, ben] = [newId("ath", AthleteID), newId("ath", AthleteID)];
  await seedWeek3(database.deps, { id: ana, name: "Ana" });
  await seedWeek3(database.deps, { id: ben, name: "Ben" }, { start: "2026-08-17", fullWeeks: 17 });
  const { code } = await getFriendLink(database.deps, userCaller(ben));
  const added = await acceptFriendInvite(database.deps, userCaller(ana), code);
  if (isFailure(added)) {
    throw new Error(added.error.message);
  }
  return { ana: userCaller(ana), ben: userCaller(ben) };
}

it("shows a friend's gain on a lift without levels, and no level on it", async () => {
  const { ana } = await pair();
  const { gains } = FriendsTab.parse(await friendsTab(database.deps, ana));
  // The pull-up is left out: its load would give away body weight.
  expect(gains.map((board) => board.exercise_id)).toEqual(["leg-press"]);
  const [row, ...others] = gains[0]?.rows ?? [];
  expect(others).toEqual([]);
  expect(row).toMatchObject({ display_name: "Ben", me: false, level: null });
  expect(row?.gain_pct).toBeGreaterThan(0);
  expect(row?.gain_lb).toBeGreaterThan(0);
});

it("sends a friend's gain in pounds only while they share weights", async () => {
  const { ana, ben } = await pair();
  await putFriendSharing(database.deps, ben, { days: true, workouts: true, strength: true, weights: false });
  const [row] = (await friendsTab(database.deps, ana)).gains[0]?.rows ?? [];
  expect(row?.gain_pct).toBeGreaterThan(0);
  expect(row?.gain_lb).toBeNull();
});

it("has nothing to show for a friend who started two weeks ago, or one who hides their strength", async () => {
  const { ana, ben } = await pair();
  expect((await friendsTab(database.deps, ben)).gains).toEqual([]);
  await putFriendSharing(database.deps, ben, { days: true, workouts: true, strength: false, weights: true });
  expect((await friendsTab(database.deps, ana)).gains).toEqual([]);
});
