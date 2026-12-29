// A block keeps two lifters apart in challenges with several friends too: the one
// who blocked leaves, the rest play on, and neither is told or sees the other.
import type { ChallengeSpec } from "@topset/schema/challenges.ts";
import { ChallengeID } from "@topset/schema/ids.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { friendBlocks } from "../src/db/friends.ts";
import type { Caller, Deps } from "../src/services/caller.ts";
import { blockFriend, unblockFriend } from "../src/services/friendBlocking.ts";
import { acceptChallenge } from "../src/services/friendChallengeAnswers.ts";
import { getChallenges } from "../src/services/friendChallengeReads.ts";
import { startChallenge } from "../src/services/friendChallengeStart.ts";
import { acceptFriendInvite, getFriendLink } from "../src/services/friendLinks.ts";
import { friendsTab } from "../src/services/friendReads.ts";
import { isFailure } from "../src/services/failures.ts";
import { removeFriend } from "../src/services/friendships.ts";
import { newId } from "../src/services/ids.ts";
import { writeMeta } from "../src/services/rows.ts";
import { SEED_NOW, createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { befriend, lifter } from "./friendCircle.ts";
import { PLAIN_CHALLENGE } from "./plainChallenge.ts";

let database: TestDatabase;
const at = (iso: string): Deps => ({ ...database.deps, now: () => new Date(iso) });
const today = (): Deps => at(SEED_NOW.toISOString());
const AFTER_WEEK = "2026-12-22T12:00:00Z";

/** Mia's friends Ana, Cal and Dee, with Ana and Cal friends too. */
async function group() {
  const deps = today();
  const [ana, mia, cal, dee] = await Promise.all(
    ["Ana Hart", "Mia", "Cal Oak", "Dee"].map(async (n) => lifter(deps, n)),
  );
  if (ana === undefined || mia === undefined || cal === undefined || dee === undefined) {
    throw new Error("Four lifters were made");
  }
  await befriend(deps, ana, mia);
  await befriend(deps, cal, mia);
  await befriend(deps, dee, mia);
  await befriend(deps, ana, cal);
  return { ana, mia, cal, dee };
}

async function start(by: Caller, friends: readonly Caller[]) {
  const spec: ChallengeSpec = {
    id: newId("chl", ChallengeID),
    kind: "week",
    friend_ids: friends.map((friend) => friend.athleteId),
    exercise_id: null,
    weeks: null,
    starts: "now",
    ...PLAIN_CHALLENGE,
  };
  expect(await startChallenge(today(), by, spec)).toBeNull();
  return spec.id;
}

const accept = async (id: ChallengeID, who: readonly Caller[]) => {
  const answers = await Promise.all(who.map(async (each) => acceptChallenge(today(), each, id)));
  expect(answers).toEqual(who.map(() => null));
};

const names = (members: readonly { display_name: string }[] | undefined) =>
  members?.map((member) => member.display_name).toSorted() ?? null;

/** Who the reader sees in the one challenge they have, running or asked. */
async function seenBy(reader: Caller, deps = today()) {
  const { running, invites } = await getChallenges(deps, reader);
  return names([...running, ...invites][0]?.members);
}

beforeAll(async () => {
  database = await createTestDatabase();
});

afterAll(async () => {
  await database.drop();
});

describe("a block in a challenge with several friends", () => {
  it("takes the one who blocked out of it, and the rest play on", async () => {
    const { ana, mia, cal, dee } = await group();
    const id = await start(mia, [ana, cal, dee]);
    await accept(id, [ana, cal, dee]);
    expect(await seenBy(cal)).toEqual(["Ana Hart", "Cal Oak", "Dee", "Mia"]);
    await blockFriend(today(), ana, cal.athleteId);
    expect(await seenBy(ana)).toBeNull();
    expect(await seenBy(cal)).toEqual(["Cal Oak", "Dee", "Mia"]);
    expect(await seenBy(mia)).toEqual(["Cal Oak", "Dee", "Mia"]);
  });

  it("turns down an invite they are both asked to", async () => {
    const { ana, mia, cal, dee } = await group();
    await start(mia, [ana, cal, dee]);
    await blockFriend(today(), ana, cal.athleteId);
    expect(await seenBy(ana)).toBeNull();
    expect(await seenBy(cal)).toEqual(["Cal Oak", "Dee", "Mia"]);
  });

  it("keeps them apart in a new one, and the one who asks sees only no answer", async () => {
    const { ana, mia, cal, dee } = await group();
    await blockFriend(today(), ana, cal.athleteId);
    await start(mia, [ana, cal, dee]);
    expect(await seenBy(ana)).toBeNull();
    expect(await seenBy(cal)).toEqual(["Cal Oak", "Dee", "Mia"]);
    const { invites } = await getChallenges(today(), mia);
    expect(invites[0]?.members.map((m) => m.state)).toEqual(["joined", "invited", "invited", "invited"]);
  });

  it("asks both again once it is taken back", async () => {
    const { ana, mia, cal } = await group();
    await blockFriend(today(), ana, cal.athleteId);
    await unblockFriend(today(), ana, cal.athleteId);
    await start(mia, [ana, cal]);
    expect(await seenBy(ana)).toEqual(["Ana Hart", "Cal O.", "Mia"]);
  });

  it("asks one of two who blocked each other", async () => {
    const { ana, mia, cal, dee } = await group();
    await blockFriend(today(), ana, cal.athleteId);
    await blockFriend(today(), cal, ana.athleteId);
    await start(mia, [ana, cal, dee]);
    const asked = await Promise.all([ana, cal].map(async (who) => seenBy(who)));
    expect(asked.filter((seen) => seen !== null)).toHaveLength(1);
  });

  it("hides them from each other in one from before blocks reached challenges, and in its result", async () => {
    const { ana, mia, cal, dee } = await group();
    const id = await start(mia, [ana, cal, dee]);
    await accept(id, [ana, cal, dee]);
    await removeFriend(today(), ana, cal.athleteId);
    await database.deps.db.insert(friendBlocks).values({ ...writeMeta(ana, SEED_NOW), blockedId: cal.athleteId });
    expect(await seenBy(cal)).toEqual(["Cal Oak", "Dee", "Mia"]);
    expect(await seenBy(ana)).toEqual(["Ana Hart", "Dee", "Mia"]);
    const { past } = await getChallenges(at(AFTER_WEEK), cal);
    expect(names(past[0]?.members)).toEqual(["A former friend", "Cal Oak", "Dee", "Mia"]);
  });
});

it("only the one who blocked can take it back, and then either can add the other", async () => {
  const [ana, ben] = await Promise.all([lifter(today(), "Ana"), lifter(today(), "Ben")]);
  await befriend(today(), ana, ben);
  await blockFriend(today(), ana, ben.athleteId);
  expect((await friendsTab(today(), ana)).blocked).toEqual([{ athlete_id: ben.athleteId, display_name: "Ben" }]);
  expect((await friendsTab(today(), ben)).blocked).toEqual([]);
  const { code } = await getFriendLink(today(), ana);
  await unblockFriend(today(), ben, ana.athleteId);
  expect(isFailure(await acceptFriendInvite(today(), ben, code))).toBe(true);
  await unblockFriend(today(), ana, ben.athleteId);
  await unblockFriend(today(), ana, ben.athleteId);
  const tab = await friendsTab(today(), ana);
  expect([tab.blocked, tab.people]).toEqual([[], []]);
  expect(isFailure(await acceptFriendInvite(today(), ben, code))).toBe(false);
});
