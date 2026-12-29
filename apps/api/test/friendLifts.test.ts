// Friends on one lift: who shows, their percent, and that dates, weights and
// body weight each stay with the switch that shares them.
import { AthleteID, CatalogExerciseID } from "@topset/schema/ids.ts";
import { afterAll, beforeAll, expect, it } from "vitest";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { userCaller } from "../src/services/caller.ts";
import { isFailure } from "../src/services/failures.ts";
import { friendLifts, showsLoad } from "../src/services/friendLifts.ts";
import { acceptFriendInvite, getFriendLink } from "../src/services/friendLinks.ts";
import { friendPage, friendsTab } from "../src/services/friendReads.ts";
import { putFriendSharing } from "../src/services/friendships.ts";
import { newId } from "../src/services/ids.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";

const BENCH = CatalogExerciseID.parse("barbell-bench-press");
const ALL = { days: true, workouts: true, strength: true, weights: true };

let database: TestDatabase;

beforeAll(async () => {
  database = await createTestDatabase();
});

afterAll(async () => {
  await database.drop();
});

async function pair() {
  const [ana, ben] = [newId("ath", AthleteID), newId("ath", AthleteID)];
  await seedWeek3(database.deps, { id: ana, name: "Ana" });
  await seedWeek3(database.deps, { id: ben, name: "Ben" });
  const { code } = await getFriendLink(database.deps, userCaller(ben));
  const added = await acceptFriendInvite(database.deps, userCaller(ana), code);
  if (isFailure(added)) {
    throw new Error(added.error.message);
  }
  return { ana: userCaller(ana), ben: userCaller(ben) };
}

const liftOf = async (caller: ReturnType<typeof userCaller>) =>
  (await friendLifts(database.deps, caller, { exerciseId: BENCH })).friends;

it("shows a friend's lift with every set from the start, and in percent with no weight once they turn weights off", async () => {
  const { ana, ben } = await pair();
  const [shared] = await liftOf(ana);
  expect(shared).toMatchObject({ display_name: "Ben", weights: true });
  expect(shared?.days.every((day) => day.e1rm_lb !== null && day.top_set !== null)).toBe(true);
  expect(shared?.days.every((day) => day.sets.length > 1)).toBe(true);
  expect(shared?.days.every((day) => day.sets.some((set) => set.load_lb === day.top_set?.load_lb))).toBe(true);
  await putFriendSharing(database.deps, ben, { ...ALL, weights: false });
  const [friend] = await liftOf(ana);
  expect(friend).toMatchObject({ display_name: "Ben", weights: false });
  expect(friend?.days[0]?.gain_pct).toBe(0);
  expect(friend?.days.every((day) => day.e1rm_lb === null && day.top_set === null)).toBe(true);
  expect(friend?.days.flatMap((day) => day.sets)).toEqual([]);
  expect(friend?.days.map((day) => day.local_date)).toEqual(friend?.days.map((day) => day.local_date).toSorted());
});

it("answers with one friend alone when asked for one, and with nobody for someone who isn't a friend", async () => {
  const { ana, ben } = await pair();
  const other = await pair();
  const { code } = await getFriendLink(database.deps, other.ben);
  await acceptFriendInvite(database.deps, ana, code);
  expect(await liftOf(ana)).toHaveLength(2);
  const one = await friendLifts(database.deps, ana, { exerciseId: BENCH, friendId: ben.athleteId });
  expect(one.friends.map((friend) => friend.athlete_id)).toEqual([ben.athleteId]);
  expect((await friendLifts(database.deps, ana, { exerciseId: BENCH, friendId: other.ana.athleteId })).friends).toEqual(
    [],
  );
});

it("counts the times in the last 4 weeks", async () => {
  const { ana } = await pair();
  const [friend] = await liftOf(ana);
  expect(friend?.times).toBe(friend?.days.length);
});

it.each(["days", "strength"] as const)("leaves out a friend who doesn't share %s", async (hidden) => {
  const { ana, ben } = await pair();
  await putFriendSharing(database.deps, ben, { ...ALL, [hidden]: false });
  expect(await liftOf(ana)).toEqual([]);
  const tab = await friendsTab(database.deps, ana);
  expect(tab.people.find((person) => !person.me)?.lifts).toEqual([]);
});

it("names the lifts to compare on the Friends tab, so History knows whose it can show", async () => {
  const { ana } = await pair();
  const tab = await friendsTab(database.deps, ana);
  expect(tab.people.find((person) => !person.me)?.lifts).toContain(BENCH);
});

const trainedBy = async (caller: ReturnType<typeof userCaller>, friend: ReturnType<typeof userCaller>) => {
  const page = await friendPage(database.deps, caller, friend.athleteId);
  if (isFailure(page)) {
    throw new Error(page.error.message);
  }
  return page.trained;
};

it("lists every lift a friend shows on their page, the last trained first, with no weight once they turn weights off", async () => {
  const { ana, ben } = await pair();
  const lifts = await trainedBy(ana, ben);
  const tab = await friendsTab(database.deps, ana);
  const shown = tab.people.find((person) => !person.me)?.lifts ?? [];
  expect(lifts.map((lift) => lift.exercise_id).toSorted()).toEqual(shown.toSorted());
  const days = lifts.map((lift) => lift.last_date ?? "");
  expect(days).toEqual(days.toSorted().toReversed());
  expect(lifts.every((lift) => lift.e1rm_lb !== null && (lift.weight?.load_lb ?? 0) > 0)).toBe(true);
  await putFriendSharing(database.deps, ben, { ...ALL, weights: false });
  expect((await trainedBy(ana, ben)).every((lift) => lift.e1rm_lb === null && lift.weight === null)).toBe(true);
});

it("lists no lifts from a friend who hides strength, and no days or their order from one who hides days", async () => {
  const { ana, ben } = await pair();
  await putFriendSharing(database.deps, ben, { ...ALL, days: false });
  const lifts = await trainedBy(ana, ben);
  expect(lifts.length).toBeGreaterThan(0);
  expect(lifts.every((lift) => lift.last_date === null && lift.weight?.was === null)).toBe(true);
  const ids = lifts.map((lift) => lift.exercise_id);
  expect(ids).toEqual(ids.toSorted((a, b) => a.localeCompare(b)));
  await putFriendSharing(database.deps, ben, { ...ALL, strength: false });
  expect(await trainedBy(ana, ben)).toEqual([]);
});

it("shows nobody who isn't a friend", async () => {
  const { ana } = await pair();
  await pair();
  expect(await liftOf(ana)).toHaveLength(1);
});

it("never shows a lift whose load is mostly body weight", async () => {
  const { ana } = await pair();
  const pullUp = CatalogExerciseID.parse("pull-up");
  expect(showsLoad(pullUp)).toBe(false);
  expect(showsLoad(BENCH)).toBe(true);
  expect(await friendLifts(database.deps, ana, { exerciseId: pullUp })).toEqual({ exercise_id: pullUp, friends: [] });
});

it("marks a friend's days with a new best among the days they trained, and none once they hide either", async () => {
  const { ana, ben } = await pair();
  const benFrom = async () => (await friendsTab(database.deps, ana)).people.find((person) => !person.me);
  const shown = await benFrom();
  expect(shown?.best_days.length).toBeGreaterThan(0);
  expect(shown?.days).toEqual(expect.arrayContaining(shown?.best_days ?? [""]));
  await putFriendSharing(database.deps, ben, { ...ALL, strength: false });
  expect((await benFrom())?.best_days).toEqual([]);
  await putFriendSharing(database.deps, ben, { ...ALL, days: false });
  expect((await benFrom())?.best_days).toEqual([]);
});
