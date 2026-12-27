// The challenges that start themselves: on is all it takes, everyone is ranked
// among their own friends, a week counts from its Monday, and a month leaves one trophy.
import type { AutomaticKind } from "@topset/schema/automaticChallenges.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { getAutomatic, setAutomatic } from "../src/services/automaticChallenges.ts";
import type { Caller } from "../src/services/caller.ts";
import { friendPage } from "../src/services/friendReads.ts";
import { getChallenges } from "../src/services/friendChallengeReads.ts";
import { friendLeaderboard } from "../src/services/friendLeaderboard.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { WEDNESDAY, at, logSet, threeFriends } from "./playedGame.ts";

const MILE = 1609.344;
const MONDAY = "2026-12-14T15:00:00Z";
/** The Monday after, once Sunday has settled everywhere. */
const NEXT_MONDAY = "2026-12-21T20:00:00Z";
/** December's last week is over. */
const JANUARY = "2027-01-04T20:00:00Z";
let database: TestDatabase;

beforeAll(async () => {
  database = await createTestDatabase();
});

afterAll(async () => {
  await database.drop();
});

const turn = async (who: Caller, kind: AutomaticKind, iso = MONDAY) =>
  setAutomatic(at(database, iso), who, { kind, on: true });
const turnOff = async (who: Caller, kind: AutomaticKind) =>
  setAutomatic(at(database, WEDNESDAY), who, { kind, on: false });

async function one(who: Caller, kind: AutomaticKind, iso: string) {
  const found = (await getAutomatic(at(database, iso), who)).challenges.find((c) => c.kind === kind);
  if (found === undefined) {
    throw new Error("All five are always there");
  }
  return found;
}

const walk = async (who: Caller, miles: number, seconds = 3600) =>
  logSet(database, who, { exercise: "outdoor-run", distance_m: MILE * miles, duration_s: seconds });

/** Ana, Ben and Cy with a kind on from Monday; Ben ran 5 miles and Ana 3. */
async function onMiles() {
  const friends = await threeFriends(database);
  const { ana, ben, cy } = friends;
  await Promise.all([ana, ben, cy].map(async (who) => turn(who, "miles")));
  await walk(ana, 3);
  await walk(ben, 5);
  return friends;
}

describe("the switch", () => {
  it("has every kind off to begin with, and reads nobody's training", async () => {
    const { ana } = await threeFriends(database);
    const { challenges, wins } = await getAutomatic(at(database, WEDNESDAY), ana);
    expect(challenges.map((c) => [c.kind, c.every, c.on, c.answered])).toEqual([
      ["plan", "week", false, false],
      ["miles", "week", false, false],
      ["minutes", "week", false, false],
      ["fastest_mile", "month", false, false],
      ["new_bests", "month", false, false],
    ]);
    expect(wins).toEqual([]);
  });

  it("starts a week on the next Monday and a month on its 1st", async () => {
    const { ana, ben } = await threeFriends(database);
    await turn(ana, "miles", WEDNESDAY);
    await turn(ana, "fastest_mile", WEDNESDAY);
    expect(await one(ana, "miles", WEDNESDAY)).toMatchObject({ on: true, starts_on: "2026-12-21", now: null });
    const mile = await one(ana, "fastest_mile", WEDNESDAY);
    expect(mile).toMatchObject({ starts_on: "2026-12-01", now: { from: "2026-12-01", to: "2026-12-31" } });
    // Ben is told she has them on, and nobody but her friends is.
    expect((await one(ben, "miles", WEDNESDAY)).friends).toEqual([ana.athleteId]);
  });

  it("asks about a friend's once, and a no is an answer", async () => {
    const { ana, ben } = await threeFriends(database);
    await turn(ana, "miles");
    expect(await one(ben, "miles", WEDNESDAY)).toMatchObject({ on: false, answered: false });
    await turnOff(ben, "miles");
    expect(await one(ben, "miles", WEDNESDAY)).toMatchObject({ on: false, answered: true });
    expect((await one(ana, "miles", WEDNESDAY)).friends).toEqual([]);
  });

  it("keeps the week when turned off and back on in it", async () => {
    const { ana } = await onMiles();
    await turnOff(ana, "miles");
    expect(await one(ana, "miles", WEDNESDAY)).toMatchObject({ on: false, now: null });
    await turn(ana, "miles", WEDNESDAY);
    expect((await one(ana, "miles", WEDNESDAY)).starts_on).toBe("2026-12-14");
  });
});

describe("a week", () => {
  it("ranks everyone with it on among their own friends", async () => {
    const { ana, ben, cy } = await onMiles();
    const standings = (await one(ana, "miles", WEDNESDAY)).now?.standings ?? [];
    expect(standings.map((s) => [s.display_name, s.place, Math.round((s.score ?? 0) / MILE)])).toEqual([
      ["Ben Oak", 1, 5],
      ["Ana Hart", 2, 3],
      ["Cy Moss", expect.anything(), 0],
    ]);
    // Cy's only friend is Ana, so Ben isn't in his.
    const his = (await one(cy, "miles", WEDNESDAY)).now?.standings ?? [];
    expect(his.map((s) => s.athlete_id)).toEqual([ana.athleteId, cy.athleteId]);
    expect(his.map((s) => s.athlete_id)).not.toContain(ben.athleteId);
  });

  it("leaves out whoever hasn't trained", async () => {
    const { ana, cy } = await threeFriends(database);
    const nextWeek = "2026-12-21T15:00:00Z";
    await turn(ana, "miles", nextWeek);
    await turn(cy, "miles", nextWeek);
    const standings = (await one(ana, "miles", nextWeek)).now?.standings ?? [];
    expect(standings.map((s) => [s.place, s.score])).toEqual([
      [null, null],
      [null, null],
    ]);
  });

  it("says who won it once it is over everywhere, and counts the week for them", async () => {
    const { ana, ben } = await onMiles();
    expect((await one(ana, "miles", "2026-12-21T06:00:00Z")).last).toBeNull();
    const { last, now } = await one(ana, "miles", NEXT_MONDAY);
    expect(last).toMatchObject({ from: "2026-12-14", to: "2026-12-20" });
    expect(last?.standings[0]).toMatchObject({ athlete_id: ben.athleteId, place: 1, weeks_won: 1 });
    expect(now?.standings.find((s) => s.athlete_id === ben.athleteId)?.weeks_won).toBe(1);
  });

  it("counts sets of the plan and never past it", async () => {
    const { ana, ben } = await threeFriends(database);
    await turn(ana, "plan");
    await turn(ben, "plan");
    const standings = (await one(ana, "plan", WEDNESDAY)).now?.standings ?? [];
    expect(standings).toHaveLength(2);
    for (const { score, planned } of standings) {
      expect(planned).toBeGreaterThan(0);
      expect(score).toBeLessThanOrEqual(planned ?? 0);
    }
  });
});

describe("a month", () => {
  it("gives whoever won the most weeks one trophy, once, on every page that counts them", async () => {
    const { ana, ben } = await onMiles();
    expect((await getAutomatic(at(database, NEXT_MONDAY), ben)).wins).toEqual([]);
    const { wins } = await getAutomatic(at(database, JANUARY), ben);
    expect(wins).toEqual([{ kind: "miles", month: "2026-12-01", weeks_won: 1, weeks: 1, score: null }]);
    expect((await getAutomatic(at(database, JANUARY), ana)).wins).toEqual([]);
    // What is stored stays as it was, whatever is logged later.
    await walk(ana, 20);
    expect((await getAutomatic(at(database, JANUARY), ben)).wins).toHaveLength(1);

    const cup = [{ kind: "miles_won", count: 1 }];
    const board = await friendLeaderboard(at(database, JANUARY), ana);
    expect(board.people.find((p) => p.athlete_id === ben.athleteId)?.trophies).toEqual(cup);
    expect((await getChallenges(at(database, JANUARY), ben)).trophies).toEqual(cup);
    expect(await friendPage(at(database, JANUARY), ana, ben.athleteId)).toMatchObject({ trophies: cup });
  });

  it("goes to the fastest mile in it, the fewest seconds first", async () => {
    const { ana, ben, cy } = await threeFriends(database);
    await Promise.all([ana, ben, cy].map(async (who) => turn(who, "fastest_mile", WEDNESDAY)));
    await walk(ana, 1, 500);
    await walk(ben, 1, 470);
    const standings = (await one(ana, "fastest_mile", WEDNESDAY)).now?.standings ?? [];
    expect(standings.map((s) => [s.athlete_id, s.place, s.score])).toEqual([
      [ben.athleteId, 1, 470],
      [ana.athleteId, 2, 500],
      [cy.athleteId, 3, null],
    ]);
    const { wins } = await getAutomatic(at(database, JANUARY), ben);
    expect(wins).toEqual([{ kind: "fastest_mile", month: "2026-12-01", weeks_won: null, weeks: null, score: 470 }]);
  });

  it("has no result with only one person training", async () => {
    const { ben } = await threeFriends(database);
    await turn(ben, "new_bests");
    expect((await getAutomatic(at(database, JANUARY), ben)).wins).toEqual([]);
  });
});
