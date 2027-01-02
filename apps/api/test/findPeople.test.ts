// Find people: everyone by first name and last initial once their own app has
// told them, the count of all of them, and asking someone found there.
import type { FindPeople } from "@topset/schema/findPeople.ts";
import type { FeatureName } from "@topset/schema/features.ts";
import { DEFAULT_SHARING } from "@topset/schema/friends.ts";
import { FriendReportID, NamedPersonID } from "@topset/schema/ids.ts";
import { afterEach, beforeEach, describe, expect, it } from "vitest";
import { featureTargets, namedPeople } from "../src/db/people.ts";
import type { Caller } from "../src/services/caller.ts";
import { deleteAccount } from "../src/services/deleteAccount.ts";
import { isFailure } from "../src/services/failures.ts";
import { findPeople } from "../src/services/findPeople.ts";
import { shortName } from "../src/services/firstName.ts";
import { blockFriend, reportFriend } from "../src/services/friendBlocking.ts";
import { acceptAsk, askFriend } from "../src/services/friendRequests.ts";
import { friendPhoto, putPhoto } from "../src/services/friendPhotos.ts";
import { friendsTab } from "../src/services/friendReads.ts";
import { getFriendSharing, putFriendSharing } from "../src/services/friendships.ts";
import { newId } from "../src/services/ids.ts";
import { writeMeta } from "../src/services/rows.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { asksOf, befriend, codeOf, lifter } from "./friendCircle.ts";

let database: TestDatabase;
let ana: Caller;

const deps = () => database.deps;

async function turnOn(feature: FeatureName) {
  const meta = writeMeta(ana, deps().now());
  await deps()
    .db.insert(featureTargets)
    .values({ ...meta, feature, target: "everyone" });
}

/** A lifter whose app has told them they're listed, unless `listed` says otherwise. */
async function listed(name: string, isListed: boolean | null = true) {
  const caller = await lifter(deps(), name);
  if (isListed !== null) {
    await putFriendSharing(deps(), caller, { ...DEFAULT_SHARING, listed: isListed });
  }
  return caller;
}

async function found(reader = ana): Promise<FindPeople> {
  const people = await findPeople(deps(), reader);
  if (isFailure(people)) {
    throw new Error(people.error.message);
  }
  return people;
}

const names = async (reader = ana) => (await found(reader)).people.map((each) => each.name);

beforeEach(async () => {
  database = await createTestDatabase();
  ana = await listed("Ana Diaz");
  await turnOn("find_people");
});

afterEach(async () => {
  await database.drop();
});

describe("the list", () => {
  it("names everyone told but the reader, A to Z, and nothing else about them", async () => {
    const sam = await listed("sam rodriguez");
    const ben = await listed("Ben");
    await befriend(deps(), ana, ben);
    expect(await found()).toEqual({
      lifters: 3,
      people: [
        { athlete_id: ben.athleteId, name: "Ben", standing: "friend", also: [] },
        { athlete_id: sam.athleteId, name: "Sam R.", standing: "stranger", also: [] },
      ],
      to_come: 0,
    });
  });

  it("counts someone not told yet without naming them, and someone who switched it off", async () => {
    await listed("Uma", null);
    await listed("Oli", false);
    expect(await found()).toEqual({ lifters: 3, people: [], to_come: 1 });
  });

  it("never lists someone with no name of their own, or an email for a name", async () => {
    await listed("Lifter");
    await listed("sam@example.com");
    expect(await found()).toEqual({ lifters: 3, people: [], to_come: 0 });
  });

  it("leaves out a test account, and doesn't count it", async () => {
    const test = await listed("Demo");
    const id = NamedPersonID.parse("per_00000000000000000000000001");
    await deps()
      .db.insert(namedPeople)
      .values({ ...writeMeta(ana, deps().now()), id, lifterId: test.athleteId, groups: ["test"] });
    expect(await found()).toEqual({ lifters: 1, people: [], to_come: 0 });
    expect(codeOf(await askFriend(deps(), ana, test.athleteId))).toBe("not_found");
  });
});

describe("who it leaves out", () => {
  it("drops a deleted account from the list and the count", async () => {
    const sam = await listed("Sam Hill");
    await deleteAccount(deps(), sam);
    expect(await found()).toEqual({ lifters: 1, people: [], to_come: 0 });
  });

  it("says who knows someone only when two names read the same, and only if both friends can be found that way", async () => {
    const [maya, one, two, cy, hidden] = await Promise.all([
      listed("Maya"),
      listed("Sam Reed"),
      listed("Sam Ross"),
      listed("Cy"),
      listed("Sam Ray"),
    ]);
    await befriend(deps(), ana, maya);
    await Promise.all([one, cy, hidden].map(async (each) => befriend(deps(), each, maya)));
    await putFriendSharing(deps(), hidden, { ...DEFAULT_SHARING, friends_of_friends: false });
    const also = new Map((await found()).people.map((each) => [each.athlete_id, each.also]));
    expect([one, two, cy, hidden].map((each) => also.get(each.athleteId))).toEqual([["Maya"], [], [], []]);
  });

  it("isn't there for a lifter it isn't on for", async () => {
    const sam = await listed("Sam Hill");
    await deps().db.delete(featureTargets);
    const refused = await findPeople(deps(), ana);
    expect(isFailure(refused) && refused.error.code).toBe("not_found");
    expect(codeOf(await askFriend(deps(), ana, sam.athleteId))).toBe("not_found");
  });
});

describe("asking someone found there", () => {
  it("asks, says where it came from, and a yes makes the friendship", async () => {
    const sam = await listed("Sam Hill");
    expect(await askFriend(deps(), ana, sam.athleteId)).toBeNull();
    expect((await found()).people.map((each) => each.standing)).toEqual(["asked"]);
    expect(await asksOf(deps(), sam)).toMatchObject([{ display_name: "Ana Diaz", mutual: [], from_list: true }]);
    expect(await acceptAsk(deps(), sam, ana.athleteId)).toBeNull();
    expect((await found()).people.map((each) => each.standing)).toEqual(["friend"]);
  });

  it("refuses someone not told yet, and someone who switched it off", async () => {
    const [untold, off] = await Promise.all([listed("Uma", null), listed("Oli", false)]);
    expect(codeOf(await askFriend(deps(), ana, untold.athleteId))).toBe("not_found");
    expect(codeOf(await askFriend(deps(), ana, off.athleteId))).toBe("not_found");
  });

  it("never opens a photo to someone who only found the name", async () => {
    const sam = await listed("Sam Hill");
    const jpeg = Buffer.concat([Buffer.from("/9j/", "base64"), Buffer.alloc(100, 7)]).toString("base64");
    expect(await putPhoto(deps(), sam, { jpeg_base64: jpeg })).toBeNull();
    const photo = await friendPhoto(deps(), ana, sam.athleteId);
    expect(isFailure(photo)).toBe(true);
  });
});

describe("hiding and reporting a name", () => {
  it("keeps the two off each other's list, and names a hidden one only as it was listed", async () => {
    const sam = await listed("Sam Hill");
    await blockFriend(deps(), ana, sam.athleteId);
    expect([await names(), await names(sam)]).toEqual([[], []]);
    expect(codeOf(await askFriend(deps(), sam, ana.athleteId))).toBe("not_found");
    expect((await friendsTab(deps(), ana)).blocked).toEqual([{ athlete_id: sam.athleteId, display_name: "Sam H." }]);
  });

  it("takes a report about a stranger's name, and hides them", async () => {
    const sam = await listed("Rude Name");
    const spec = { id: newId("frp", FriendReportID), reason: "name" as const };
    await reportFriend(deps(), ana, { other: sam.athleteId, spec });
    expect(await names()).toEqual([]);
  });
});

it("keeps the switch when an older app saves the others", async () => {
  await putFriendSharing(deps(), ana, { ...DEFAULT_SHARING, days: false });
  expect(await getFriendSharing(deps(), ana)).toMatchObject({ days: false, listed: true });
});

it.each([
  ["sam rodriguez", "Sam R."],
  ["Sam", "Sam"],
  ["  Ana  Maria de la Cruz ", "Ana C."],
  ["Zoë Étienne", "Zoë É."],
  ["Jo 😀", "Jo"],
  ["", ""],
])("lists %j as %j", (name, short) => {
  expect(shortName(name)).toBe(short);
});
