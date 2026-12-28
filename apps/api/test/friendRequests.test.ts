// Asking a friend's friend to be friends, and answering: nothing of anyone's
// training shows before a yes, a no is quiet, and a block or a deleted account
// takes a request with it.
import { FRIEND_ASKS_A_DAY } from "@topset/schema/friends.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { deleteAccount } from "../src/services/deleteAccount.ts";
import { isFailure } from "../src/services/failures.ts";
import { friendPage, friendsTab } from "../src/services/friendReads.ts";
import { acceptAsk, askFriend, declineAsk } from "../src/services/friendRequests.ts";
import { blockFriend } from "../src/services/friendBlocking.ts";
import { removeFriend } from "../src/services/friendships.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { asksOf, befriend, circle, codeOf, lifter, standings } from "./friendCircle.ts";

let database: TestDatabase;

const deps = () => database.deps;

beforeAll(async () => {
  database = await createTestDatabase();
});

afterAll(async () => {
  await database.drop();
});

describe("asking", () => {
  it("waits for a yes, and shares nothing before it", async () => {
    const { ana, mia, cal } = await circle(deps());
    expect(await askFriend(deps(), ana, cal.athleteId)).toBeNull();
    expect(await askFriend(deps(), ana, cal.athleteId)).toBeNull();
    expect(await standings(deps(), ana, mia)).toEqual([
      ["Cal", "asked"],
      ["Ana", "me"],
    ]);
    expect(await asksOf(deps(), cal)).toMatchObject([
      { athlete_id: ana.athleteId, display_name: "Ana", mutual: ["Mia"] },
    ]);
    expect(isFailure(await friendPage(deps(), ana, cal.athleteId))).toBe(true);
    expect(isFailure(await friendPage(deps(), cal, ana.athleteId))).toBe(true);
  });

  it("a yes makes them friends both ways, and tells only the one who asked", async () => {
    const { ana, cal } = await circle(deps());
    await askFriend(deps(), ana, cal.athleteId);
    expect(await acceptAsk(deps(), cal, ana.athleteId)).toBeNull();
    expect(await acceptAsk(deps(), cal, ana.athleteId)).toBeNull();
    expect(await asksOf(deps(), cal)).toEqual([]);
    const [anas, cals] = await Promise.all([friendsTab(deps(), ana), friendsTab(deps(), cal)]);
    expect(anas.people.find((p) => p.athlete_id === cal.athleteId)).toMatchObject({
      said_yes: true,
      joined_you: false,
    });
    expect(cals.people.find((p) => p.athlete_id === ana.athleteId)).toMatchObject({
      said_yes: false,
      joined_you: false,
    });
  });

  it("a no is quiet: it still reads asked, and asking again reaches nobody", async () => {
    const { ana, mia, cal } = await circle(deps());
    await askFriend(deps(), ana, cal.athleteId);
    await declineAsk(deps(), cal, ana.athleteId);
    expect(await askFriend(deps(), ana, cal.athleteId)).toBeNull();
    expect(await asksOf(deps(), cal)).toEqual([]);
    expect(await standings(deps(), ana, mia)).toContainEqual(["Cal", "asked"]);
    // Cal can change their mind by asking Ana.
    await askFriend(deps(), cal, ana.athleteId);
    expect(await standings(deps(), ana, mia)).toContainEqual(["Cal", "friend"]);
  });
});

describe("a request", () => {
  it("two people asking each other become friends", async () => {
    const { ana, mia, cal } = await circle(deps());
    await askFriend(deps(), ana, cal.athleteId);
    await askFriend(deps(), cal, ana.athleteId);
    expect(await standings(deps(), cal, mia)).toContainEqual(["Ana", "friend"]);
    expect(await asksOf(deps(), cal)).toEqual([]);
  });

  it("reaches someone whose friend in common has since gone", async () => {
    const { ana, mia, cal } = await circle(deps());
    await askFriend(deps(), ana, cal.athleteId);
    await removeFriend(deps(), cal, mia.athleteId);
    expect(await asksOf(deps(), cal)).toMatchObject([{ display_name: "Ana", mutual: [] }]);
    expect(await acceptAsk(deps(), cal, ana.athleteId)).toBeNull();
  });

  it("needs a request to accept, and a block takes one back", async () => {
    const { ana, cal } = await circle(deps());
    expect(codeOf(await acceptAsk(deps(), cal, ana.athleteId))).toBe("not_found");
    await askFriend(deps(), ana, cal.athleteId);
    await blockFriend(deps(), cal, ana.athleteId);
    expect(await asksOf(deps(), cal)).toEqual([]);
    expect(codeOf(await acceptAsk(deps(), cal, ana.athleteId))).toBe("not_found");
  });

  it("goes when the one who asked opens a friend link instead, or deletes their account", async () => {
    const { ana, cal } = await circle(deps());
    await askFriend(deps(), ana, cal.athleteId);
    await befriend(deps(), ana, cal);
    expect(await asksOf(deps(), cal)).toEqual([]);
    const other = await circle(deps());
    await askFriend(deps(), other.ana, other.cal.athleteId);
    await askFriend(deps(), other.cal, other.mia.athleteId);
    await deleteAccount(deps(), other.ana);
    expect(await asksOf(deps(), other.cal)).toEqual([]);
    await deleteAccount(deps(), other.cal);
  });

  it(`stops at ${FRIEND_ASKS_A_DAY} people a day`, async () => {
    const { ana, mia, cal } = await circle(deps());
    const crowd = await Promise.all(
      Array.from({ length: FRIEND_ASKS_A_DAY }, async (_, n) => lifter(deps(), `Lifter ${n}`)),
    );
    await Promise.all(crowd.map(async (each) => befriend(deps(), each, mia)));
    const asked = await Promise.all(crowd.map(async (each) => askFriend(deps(), ana, each.athleteId)));
    expect(asked.every((refused) => refused === null)).toBe(true);
    expect(codeOf(await askFriend(deps(), ana, cal.athleteId))).toBe("not_allowed");
  });
});
