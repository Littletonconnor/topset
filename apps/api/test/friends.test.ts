// Friends: a friendship is made only through a friend link, both ways at
// once; each friend's figures pass through their sharing switches; remove,
// block and report end it; a stranger reads nothing.
import { FriendPage } from "@topset/schema/friendPage.ts";
import { FriendsTab } from "@topset/schema/friendsTab.ts";
import { AthleteID, FriendReportID } from "@topset/schema/ids.ts";
import { eq } from "drizzle-orm";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { athletes } from "../src/db/athletes.ts";
import { userCaller } from "../src/services/caller.ts";
import { acceptFriendInvite, getFriendInvite, getFriendLink, replaceFriendLink } from "../src/services/friendLinks.ts";
import { friendPage, friendsTab } from "../src/services/friendReads.ts";
import { blockFriend, reportFriend } from "../src/services/friendBlocking.ts";
import { putFriendSharing, removeFriend } from "../src/services/friendships.ts";
import { isFailure } from "../src/services/failures.ts";
import { newId } from "../src/services/ids.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";

let database: TestDatabase;

const deps = () => database.deps;

/** A fresh week3 lifter. Each test makes its own, because the suite runs tests in a shuffled order. */
async function lifter(name: string) {
  const id = newId("ath", AthleteID);
  await seedWeek3(database.deps, { id, name });
  return userCaller(id);
}

type Lifter = Awaited<ReturnType<typeof lifter>>;

async function befriend(a: Lifter, b: Lifter) {
  const { code } = await getFriendLink(deps(), b);
  const added = await acceptFriendInvite(deps(), a, code);
  if (isFailure(added)) {
    throw new Error(added.error.message);
  }
  return added;
}

/** Everyone on the reader's tab, and whether the reader is told they joined. */
async function joined(reader: Lifter) {
  return FriendsTab.parse(await friendsTab(deps(), reader)).people.map((p) => [p.display_name, p.joined_you]);
}

async function pair() {
  const ana = await lifter("Ana");
  const ben = await lifter("Ben");
  await befriend(ana, ben);
  return { ana, ben };
}

beforeAll(async () => {
  database = await createTestDatabase();
});

afterAll(async () => {
  await database.drop();
});

describe("a friend link", () => {
  it("stays the same until replaced, and the old one then stops working", async () => {
    const [ana, dan] = [await lifter("Ana"), await lifter("Dan")];
    const first = await getFriendLink(deps(), dan);
    expect(await getFriendLink(deps(), dan)).toEqual(first);
    expect(first.url).toBe(`https://mcp.gettopset.app/f/${first.code}`);
    const next = await replaceFriendLink(deps(), dan);
    expect(next.code).not.toBe(first.code);
    expect(isFailure(await getFriendInvite(deps(), ana, first.code))).toBe(true);
    expect(await getFriendInvite(deps(), ana, next.code)).toEqual({
      athlete_id: dan.athleteId,
      display_name: "Dan",
      already_friends: false,
    });
  });

  it("can't add its own owner", async () => {
    const ana = await lifter("Ana");
    const { code } = await getFriendLink(deps(), ana);
    const refused = await acceptFriendInvite(deps(), ana, code);
    expect(isFailure(refused) && refused.error.code).toBe("not_allowed");
  });

  it("makes the friendship both ways, and opening it again changes nothing", async () => {
    const [ana, ben] = [await lifter("Ana"), await lifter("Ben")];
    expect((await friendsTab(deps(), ana)).people).toEqual([]);
    const added = await befriend(ana, ben);
    expect(added.athlete_id).toBe(ben.athleteId);
    await befriend(ana, ben);
    const anas = await friendsTab(deps(), ana);
    const bens = await friendsTab(deps(), ben);
    expect(anas.people.map((p) => `${p.display_name}:${String(p.me)}`)).toEqual(["Ana:true", "Ben:false"]);
    expect(bens.people.map((p) => p.display_name)).toEqual(["Ben", "Ana"]);
    const { code } = await getFriendLink(deps(), ben);
    expect(await getFriendInvite(deps(), ana, code)).toMatchObject({ already_friends: true });
  });

  it("tells its owner who joined through it, and never the one who joined", async () => {
    const { ana, ben } = await pair();
    expect(await joined(ben)).toEqual([
      ["Ben", false],
      ["Ana", true],
    ]);
    expect(await joined(ana)).toEqual([
      ["Ana", false],
      ["Ben", false],
    ]);
    // Ben opening Ana's link later changes nothing: they were friends already.
    await befriend(ben, ana);
    expect(await joined(ana)).toContainEqual(["Ben", false]);
  });
});

describe("the Friends tab", () => {
  it("shows a friend's week and workouts, and their weights until they turn them off", async () => {
    const { ana, ben } = await pair();
    const tab = FriendsTab.parse(await friendsTab(deps(), ana));
    expect(tab.people.find((p) => p.athlete_id === ben.athleteId)?.week?.trained).toBeGreaterThanOrEqual(0);
    expect(tab.latest.length).toBeGreaterThan(0);
    expect(tab.latest.every((w) => w.athlete_id === ben.athleteId)).toBe(true);
    expect(tab.latest.flatMap((w) => w.lifts).some((lift) => lift.top_set !== null)).toBe(true);
    await putFriendSharing(deps(), ben, { days: true, workouts: true, strength: true, weights: false });
    const hidden = await friendsTab(deps(), ana);
    expect(hidden.latest.flatMap((w) => w.lifts).every((lift) => lift.top_set === null)).toBe(true);
  });

  it("hides what a friend switched off", async () => {
    const { ana, ben } = await pair();
    await putFriendSharing(deps(), ben, { days: false, workouts: false, strength: false, weights: false });
    const tab = await friendsTab(deps(), ana);
    expect(tab.people.find((p) => p.athlete_id === ben.athleteId)?.week).toBeNull();
    expect(tab.latest).toEqual([]);
    expect(tab.strength).toEqual([]);
    expect(tab.gains).toEqual([]);
  });

  it("ties workouts to the switches the app still has: the day to Days, the lifts to Strength", async () => {
    const { ana, ben } = await pair();
    await putFriendSharing(deps(), ben, { days: true, workouts: true, strength: false, weights: true });
    const noLifts = await friendsTab(deps(), ana);
    expect(noLifts.latest.length).toBeGreaterThan(0);
    expect(noLifts.latest.filter((w) => w.metres === null).flatMap((w) => w.lifts)).toEqual([]);
    const bests = noLifts.week.plates.filter((plate) => plate.athlete_id === ben.athleteId && plate.new_best);
    expect(bests).toEqual([]);
    await putFriendSharing(deps(), ben, { days: false, workouts: true, strength: true, weights: true });
    expect((await friendsTab(deps(), ana)).latest).toEqual([]);
  });

  it("gives levels once the lifter's standards and body weight are known", async () => {
    const { ana, ben } = await pair();
    await deps().db.update(athletes).set({ sex: "male", bodyweightLb: 180 }).where(eq(athletes.id, ben.athleteId));
    const rows = (await friendsTab(deps(), ana)).strength.flatMap((board) => board.rows);
    const bens = rows.filter((row) => row.athlete_id === ben.athleteId);
    expect(bens.length).toBeGreaterThan(0);
    expect(bens.some((row) => row.level !== null)).toBe(true);
    expect(rows.filter((r) => r.athlete_id === ana.athleteId).every((r) => r.level === null)).toBe(true);
  });
});

describe("a friend's page", () => {
  it("opens for a friend and for no one else", async () => {
    const { ana, ben } = await pair();
    const cal = await lifter("Cal");
    const page = await friendPage(deps(), ana, ben.athleteId);
    expect(FriendPage.parse(page).friend.display_name).toBe("Ben");
    const others = [cal.athleteId, ana.athleteId, newId("ath", AthleteID)];
    const refused = await Promise.all(others.map(async (other) => friendPage(deps(), ana, other)));
    expect(refused.map((each) => isFailure(each) && each.error.code)).toEqual(others.map(() => "not_found"));
  });
});

describe("ending a friendship", () => {
  it("remove ends it both ways", async () => {
    const { ana, ben } = await pair();
    await removeFriend(deps(), ben, ana.athleteId);
    expect((await friendsTab(deps(), ana)).people).toEqual([]);
    expect((await friendsTab(deps(), ben)).people).toEqual([]);
  });

  it("block ends it and hides each side's link from the other", async () => {
    const { ana, ben } = await pair();
    await blockFriend(deps(), ana, ben.athleteId);
    expect((await friendsTab(deps(), ben)).people).toEqual([]);
    const [anasLink, bensLink] = await Promise.all([getFriendLink(deps(), ana), getFriendLink(deps(), ben)]);
    expect(isFailure(await acceptFriendInvite(deps(), ben, anasLink.code))).toBe(true);
    expect(isFailure(await acceptFriendInvite(deps(), ana, bensLink.code))).toBe(true);
  });

  it("report blocks too, and sending it again is safe", async () => {
    const { ana, ben } = await pair();
    const id = newId("frp", FriendReportID);
    await reportFriend(deps(), ben, { other: ana.athleteId, spec: { id, reason: "spam" } });
    await reportFriend(deps(), ben, { other: ana.athleteId, spec: { id, reason: "spam" } });
    expect((await friendsTab(deps(), ana)).people).toEqual([]);
    const { code } = await getFriendLink(deps(), ben);
    expect(isFailure(await getFriendInvite(deps(), ana, code))).toBe(true);
  });
});
