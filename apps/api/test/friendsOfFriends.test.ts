// A friend's friends: who is on the list and how many, and whose photo shows.
// Nobody is found before their app has told them, or once they turn it off.
import { DEFAULT_SHARING } from "@topset/schema/friends.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { isFailure } from "../src/services/failures.ts";
import { friendPhoto, photoVersions, putPhoto } from "../src/services/friendPhotos.ts";
import { askFriend, declineAsk } from "../src/services/friendRequests.ts";
import { blockFriend } from "../src/services/friendBlocking.ts";
import { getFriendSharing, putFriendSharing } from "../src/services/friendships.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { befriend, circle, codeOf, countOn, friendsOn, lifter, standings } from "./friendCircle.ts";

let database: TestDatabase;

const deps = () => database.deps;

beforeAll(async () => {
  database = await createTestDatabase();
});

afterAll(async () => {
  await database.drop();
});

describe("a friend's friends", () => {
  it("lists people to ask first, then friends in common, then the reader", async () => {
    const { ana, mia, cal } = await circle(deps());
    const jo = await lifter(deps(), "Jo");
    await befriend(deps(), jo, mia);
    await befriend(deps(), ana, jo);
    await befriend(deps(), jo, cal);
    expect(await friendsOn(deps(), ana, mia)).toEqual([
      { athlete_id: cal.athleteId, display_name: "Cal", standing: "stranger", photo: null, mutual: ["Jo"] },
      { athlete_id: jo.athleteId, display_name: "Jo", standing: "friend", photo: null, mutual: [] },
      { athlete_id: ana.athleteId, display_name: "Ana", standing: "me", photo: null, mutual: [] },
    ]);
  });

  it("leaves out someone not told yet, and someone who turned it off", async () => {
    const { ana, mia } = await circle(deps());
    const [untold, off] = await Promise.all([lifter(deps(), "Uma", null), lifter(deps(), "Oli", false)]);
    await Promise.all([befriend(deps(), untold, mia), befriend(deps(), off, mia)]);
    expect((await friendsOn(deps(), ana, mia))?.map((each) => each.display_name)).toEqual(["Cal", "Ana"]);
    expect(codeOf(await askFriend(deps(), ana, untold.athleteId))).toBe("not_found");
    expect(codeOf(await askFriend(deps(), ana, off.athleteId))).toBe("not_found");
  });

  it("counts someone not told yet without naming them, and never someone who turned it off", async () => {
    const { ana, mia } = await circle(deps());
    expect(await countOn(deps(), ana, mia)).toEqual({ count: 2, listed: 2 });
    const [untold, off] = await Promise.all([lifter(deps(), "Uma", null), lifter(deps(), "Oli", false)]);
    await Promise.all([befriend(deps(), untold, mia), befriend(deps(), off, mia)]);
    expect(await countOn(deps(), ana, mia)).toEqual({ count: 3, listed: 2 });
  });

  it("gives only the number for a friend not told yet, and nothing once they turn it off", async () => {
    const ana = await lifter(deps(), "Ana");
    const [zia, bo] = await Promise.all([lifter(deps(), "Zia", null), lifter(deps(), "Bo")]);
    await befriend(deps(), ana, zia);
    await befriend(deps(), bo, zia);
    expect(await countOn(deps(), ana, zia)).toEqual({ count: 2, listed: null });
    await blockFriend(deps(), bo, ana.athleteId);
    expect(await countOn(deps(), ana, zia)).toEqual({ count: 1, listed: null });
    await putFriendSharing(deps(), zia, { ...DEFAULT_SHARING, friends_of_friends: false });
    expect(await countOn(deps(), ana, zia)).toEqual({ count: null, listed: null });
  });

  it("shows nothing of a friend who turned it off, their friends included", async () => {
    const { ana, mia, cal } = await circle(deps());
    await putFriendSharing(deps(), mia, { ...DEFAULT_SHARING, friends_of_friends: false });
    expect(await friendsOn(deps(), ana, mia)).toBeNull();
    expect(codeOf(await askFriend(deps(), ana, cal.athleteId))).toBe("not_found");
  });

  it("hides a blocked lifter and the one who blocked them from each other", async () => {
    const { ana, mia, cal } = await circle(deps());
    await blockFriend(deps(), cal, ana.athleteId);
    expect(await standings(deps(), ana, mia)).toEqual([["Ana", "me"]]);
    expect(await standings(deps(), cal, mia)).toEqual([["Cal", "me"]]);
    expect(codeOf(await askFriend(deps(), ana, cal.athleteId))).toBe("not_found");
    expect(codeOf(await askFriend(deps(), cal, ana.athleteId))).toBe("not_found");
  });
});

describe("the switch", () => {
  it("is missing until the app sends it, and an older app's switches leave it as it was", async () => {
    const ana = await lifter(deps(), "Ana", null);
    expect(await getFriendSharing(deps(), ana)).toEqual(DEFAULT_SHARING);
    await putFriendSharing(deps(), ana, { ...DEFAULT_SHARING, days: false });
    expect(await getFriendSharing(deps(), ana)).not.toHaveProperty("friends_of_friends");
    await putFriendSharing(deps(), ana, { ...DEFAULT_SHARING, friends_of_friends: false });
    await putFriendSharing(deps(), ana, { ...DEFAULT_SHARING, days: false });
    expect(await getFriendSharing(deps(), ana)).toEqual({ ...DEFAULT_SHARING, days: false, friends_of_friends: false });
  });
});

describe("photos", () => {
  it("are read by someone who can find the lifter or was asked by them, and by nobody else", async () => {
    const { ana, mia, cal } = await circle(deps());
    const jpeg = Buffer.concat([Buffer.from("/9j/", "base64"), Buffer.alloc(100, 7)]).toString("base64");
    expect(await putPhoto(deps(), cal, { jpeg_base64: jpeg })).toBeNull();
    const [seen] = (await friendsOn(deps(), ana, mia)) ?? [];
    expect(await friendPhoto(deps(), ana, cal.athleteId)).toMatchObject({ version: seen?.photo });
    expect(isFailure(await friendPhoto(deps(), await lifter(deps(), "Zed"), cal.athleteId))).toBe(true);
    expect((await photoVersions(deps(), ana)).friends).toEqual([]);
    await askFriend(deps(), cal, ana.athleteId);
    await putFriendSharing(deps(), cal, { ...DEFAULT_SHARING, friends_of_friends: false });
    expect(isFailure(await friendPhoto(deps(), ana, cal.athleteId))).toBe(false);
    expect((await photoVersions(deps(), ana)).friends.map((each) => each.athlete_id)).toEqual([cal.athleteId]);
    await declineAsk(deps(), ana, cal.athleteId);
    expect(isFailure(await friendPhoto(deps(), ana, cal.athleteId))).toBe(true);
  });
});
