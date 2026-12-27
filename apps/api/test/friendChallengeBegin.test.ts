// When a challenge begins: once everyone has answered or the invite runs out,
// from that day and for as long as was picked, with nobody scored before it.
import type { Challenge } from "@topset/schema/challenges.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import type { Caller } from "../src/services/caller.ts";
import { acceptChallenge, declineChallenge, pauseChallenge } from "../src/services/friendChallengeAnswers.ts";
import { getChallenges } from "../src/services/friendChallengeReads.ts";
import { startChallenge } from "../src/services/friendChallengeStart.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { WEDNESDAY, at, gameSpec, lift, threeFriends } from "./playedGame.ts";

let database: TestDatabase;

/** Tuesday 15 December, when it is asked; the invite runs out at the same hour on Friday. */
const ASKED = "2026-12-15T20:00:00Z";
const THURSDAY = "2026-12-17T12:00:00Z";
const SATURDAY = "2026-12-19T12:00:00Z";

/** Asks both friends to a tug of war on these days. */
async function ask(days: [string, string]) {
  const people = await threeFriends(database);
  const spec = { ...gameSpec("week", [people.ben, people.cy]), starts_on: days[0], ends_on: days[1] };
  expect(await startChallenge(at(database, ASKED), people.ana, spec)).toBeNull();
  return { ...people, id: spec.id };
}

const read = async (who: Caller, iso: string) => getChallenges(at(database, iso), who);
const daysOf = (challenge: Challenge | undefined) => [challenge?.starts_on, challenge?.ends_on];
const states = (challenge: Challenge | undefined) =>
  challenge?.members.map((m) => `${m.display_name} ${m.state}`).toSorted();

beforeAll(async () => {
  database = await createTestDatabase();
});

afterAll(async () => {
  await database.drop();
});

describe("while someone still has to answer", () => {
  it("waits with no score for anyone, and says when it begins regardless", async () => {
    const { ana, ben, id } = await ask(["2026-12-15", "2026-12-21"]);
    expect(await acceptChallenge(at(database, WEDNESDAY), ben, id)).toBeNull();
    await lift(database, ben, "2026-12-16T10:00:00.000Z");
    const { invites, running } = await read(ana, WEDNESDAY);
    expect(running).toEqual([]);
    expect([invites[0]?.answer_by, ...daysOf(invites[0])]).toEqual(["2026-12-18", "2026-12-16", "2026-12-22"]);
    expect(invites[0]?.members.map((m) => m.score ?? m.trained ?? m.side ?? m.days)).toEqual([null, null, null]);
  });

  it("reads a no as not having answered", async () => {
    const { ana, ben, cy, id } = await ask(["2026-12-15", "2026-12-21"]);
    expect(await declineChallenge(at(database, WEDNESDAY), cy, id)).toBeNull();
    expect(states((await read(ana, WEDNESDAY)).invites[0])).toEqual([
      "Ana Hart joined",
      "Ben Oak invited",
      "Cy Moss invited",
    ]);
    expect(await acceptChallenge(at(database, THURSDAY), ben, id)).toBeNull();
    expect(states((await read(ana, THURSDAY)).running[0])).toEqual(["Ana Hart joined", "Ben Oak joined"]);
  });

  it("can be called off after the days first picked", async () => {
    const { ana, ben } = await threeFriends(database);
    const spec = { ...gameSpec("push_ups", [ben]), target: 100, ends_on: "2026-12-15" };
    expect(await startChallenge(at(database, ASKED), ana, spec)).toBeNull();
    expect(await pauseChallenge(at(database, THURSDAY), ana, spec.id)).toBeNull();
    expect((await read(ben, THURSDAY)).invites).toEqual([]);
  });
});

describe("once everyone has answered", () => {
  it("runs from the day of the last yes for as long, however late anyone looks", async () => {
    const { ana, ben, cy, id } = await ask(["2026-12-15", "2026-12-21"]);
    expect(await acceptChallenge(at(database, WEDNESDAY), ben, id)).toBeNull();
    await lift(database, ben, "2026-12-16T10:00:00.000Z");
    expect(await acceptChallenge(at(database, THURSDAY), cy, id)).toBeNull();
    const [begun] = (await read(ana, SATURDAY)).running;
    expect([begun?.answer_by, ...daysOf(begun)]).toEqual([null, "2026-12-17", "2026-12-23"]);
    expect(begun?.members.map((m) => m.trained)).toEqual([0, 0, 0]);
  });

  it("keeps days picked to count from one gone by", async () => {
    const { ana, ben, cy, id } = await ask(["2026-12-14", "2026-12-20"]);
    expect(await acceptChallenge(at(database, WEDNESDAY), ben, id)).toBeNull();
    await lift(database, ben, "2026-12-16T10:00:00.000Z");
    expect(await acceptChallenge(at(database, THURSDAY), cy, id)).toBeNull();
    const [begun] = (await read(ana, THURSDAY)).running;
    expect(daysOf(begun)).toEqual(["2026-12-14", "2026-12-20"]);
    expect(begun?.members.find((m) => m.display_name === "Ben Oak")?.trained).toBeGreaterThan(0);
  });
});

it("begins without whoever hasn't answered when the invite runs out", async () => {
  const { ana, ben, cy, id } = await ask(["2026-12-15", "2026-12-16"]);
  expect(await acceptChallenge(at(database, THURSDAY), ben, id)).toBeNull();
  const [begun] = (await read(ana, SATURDAY)).running;
  expect(daysOf(begun)).toEqual(["2026-12-18", "2026-12-19"]);
  expect(states(begun)).toEqual(["Ana Hart joined", "Ben Oak joined"]);
  expect((await acceptChallenge(at(database, SATURDAY), cy, id))?.error.code).toBe("not_allowed");
});
