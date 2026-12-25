// How far back a friend's workouts go: a dot a day for 13 weeks, their page
// for three months, the tab for two weeks, and no days from someone who hides them.
import { FriendPage } from "@topset/schema/friendPage.ts";
import { AthleteID } from "@topset/schema/ids.ts";
import { addDays } from "@topset/training/weeks.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { userCaller } from "../src/services/caller.ts";
import { isFailure } from "../src/services/failures.ts";
import { acceptFriendInvite, getFriendLink } from "../src/services/friendLinks.ts";
import { friendPage, friendsTab } from "../src/services/friendReads.ts";
import { putFriendSharing } from "../src/services/friendships.ts";
import { newId } from "../src/services/ids.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";

let database: TestDatabase;

const deps = () => database.deps;

async function lifter(name: string) {
  const id = newId("ath", AthleteID);
  await seedWeek3(database.deps, { id, name });
  return userCaller(id);
}

/** Two week3 lifters who are friends. Each test makes its own, because the suite runs tests in a shuffled order. */
async function pair() {
  const ana = await lifter("Ana");
  const ben = await lifter("Ben");
  const { code } = await getFriendLink(deps(), ben);
  const added = await acceptFriendInvite(deps(), ana, code);
  if (isFailure(added)) {
    throw new Error(added.error.message);
  }
  return { ana, ben };
}

beforeAll(async () => {
  database = await createTestDatabase();
});

afterAll(async () => {
  await database.drop();
});

describe("a friend's workouts", () => {
  it("sends the days each person lifted in 13 weeks, and none for someone who hides them", async () => {
    const { ana, ben } = await pair();
    const daysOf = async (id: string) => (await friendsTab(deps(), ana)).people.find((p) => p.athlete_id === id)?.days;
    const days = (await daysOf(ben.athleteId)) ?? [];
    expect(days.length).toBeGreaterThan(0);
    expect(days).toEqual([...new Set(days)].toSorted());
    expect(await daysOf(ana.athleteId)).toEqual(days);
    await putFriendSharing(deps(), ben, { days: false, workouts: true, strength: true, weights: true });
    expect(await daysOf(ben.athleteId)).toEqual([]);
  });

  it("go back three months on their page and two weeks on the tab", async () => {
    const { ana, ben } = await pair();
    const { latest } = await friendsTab(deps(), ana);
    const [newest, day] = [latest[0]?.local_date ?? "", latest.at(-1)?.local_date ?? ""];
    const later = { ...deps(), now: () => new Date(`${addDays(day, 60)}T12:00:00Z`) };
    expect((await friendsTab(later, ana)).latest).toEqual([]);
    const page = FriendPage.parse(await friendPage(later, ana, ben.athleteId));
    expect(page.workouts.map((w) => w.local_date)).toContain(day);
    const muchLater = { ...deps(), now: () => new Date(`${addDays(newest, 100)}T12:00:00Z`) };
    expect(FriendPage.parse(await friendPage(muchLater, ana, ben.athleteId)).workouts).toEqual([]);
  });
});
