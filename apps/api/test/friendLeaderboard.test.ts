// The leaderboard between friends: one trophy a challenge won, records with
// the best first, weeks held to the plan that ran then, and every friend's
// figures through their own switches.
import type { LeaderRecord } from "@topset/schema/friendLeaderboard.ts";
import type { AthleteID } from "@topset/schema/ids.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import type { Caller } from "../src/services/caller.ts";
import { playChallenge } from "../src/services/friendGamePlay.ts";
import { friendLeaderboard } from "../src/services/friendLeaderboard.ts";
import { weeksFinished } from "../src/services/friendWeeks.ts";
import { putFriendSharing } from "../src/services/friendships.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { AFTER, WEDNESDAY, at, game, logSet, result, threeFriends } from "./playedGame.ts";

const MILE = 1609.344;
let database: TestDatabase;

beforeAll(async () => {
  database = await createTestDatabase();
});

afterAll(async () => {
  await database.drop();
});

const board = async (who: Caller, iso = WEDNESDAY) => friendLeaderboard(at(database, iso), who);
const holders = (record: LeaderRecord | undefined): AthleteID[] => record?.entries.map((e) => e.athlete_id) ?? [];

describe("trophies", () => {
  it("gives the winner one for the challenge and the others none", async () => {
    const { ana, ben, id } = await game(database, "hang");
    const go = { kind: "hang", seconds: 58, at: "2026-12-16T10:00:00.000Z" } as const;
    expect(await playChallenge(at(database, WEDNESDAY), ben, { id, play: go })).toBeNull();
    expect((await result(database, { who: ana, id })).won).toEqual(["Ben Oak"]);
    const { people } = await board(ana, AFTER);
    expect(people.map((p) => [p.display_name, p.me, p.trophies])).toEqual([
      ["Ana Hart", true, []],
      ["Ben Oak", false, [{ kind: "hang_won", count: 1 }]],
      ["Cy Moss", false, []],
    ]);
  });
});

describe("records", () => {
  it("ranks the best of each, fewest seconds first for a mile", async () => {
    const { ana, ben, cy } = await threeFriends(database);
    await logSet(database, ben, { exercise: "barbell-bench-press", load_lb: 315, reps: 3 });
    await logSet(database, ana, { exercise: "outdoor-run", distance_m: MILE * 2, duration_s: 960 });
    await logSet(database, cy, { exercise: "outdoor-run", distance_m: MILE, duration_s: 470 });
    const { records } = await board(ana);
    const bench = records.find((r) => r.exercise_id === "barbell-bench-press");
    expect(holders(bench)[0]).toBe(ben.athleteId);
    expect(bench?.entries[0]?.set).toMatchObject({ load_lb: 315, reps: 3 });
    const mile = records.find((r) => r.kind === "fastest_mile");
    expect(mile?.entries.map((e) => [e.athlete_id, e.value, e.local_date])).toEqual([
      [cy.athleteId, 470, "2026-12-16"],
      [ana.athleteId, 480, "2026-12-16"],
    ]);
    expect(holders(records.find((r) => r.kind === "longest_outing"))).toEqual([ana.athleteId, cy.athleteId]);
    expect(records.find((r) => r.kind === "pull_ups")?.entries.every((e) => e.value > 0)).toBe(true);
  });
});

describe("what a friend keeps private", () => {
  it("leaves out weights yet to show, and says who keeps their lifts and days private", async () => {
    const { ana, ben } = await threeFriends(database);
    await putFriendSharing(database.deps, ben, { days: true, workouts: true, strength: true, weights: false });
    const noWeights = await board(ana);
    const bench = noWeights.records.find((r) => r.exercise_id === "barbell-bench-press");
    expect(holders(bench)).not.toContain(ben.athleteId);
    expect(bench?.private).toEqual([]);
    expect(noWeights.bests.length).toBeGreaterThan(0);
    expect(noWeights.bests.some((b) => b.athlete_id === ben.athleteId)).toBe(false);
    expect(noWeights.people.find((p) => p.athlete_id === ben.athleteId)?.new_bests).not.toBeNull();

    await putFriendSharing(database.deps, ben, { days: false, workouts: false, strength: false, weights: false });
    const off = await board(ana);
    expect(off.records.find((r) => r.kind === "lift")?.private).toEqual([ben.athleteId]);
    const nothing = off.people.find((p) => p.athlete_id === ben.athleteId);
    expect(nothing).toMatchObject({ weeks: null, new_bests: null });
  });
});

describe("weeks finished", () => {
  it("holds each week to the program that ran in it", async () => {
    const { ana } = await threeFriends(database);
    const { from, people } = await board(ana);
    expect(from).toBe("2026-09-21");
    // Weeks 1 and 2 of a four-day program, all done; week 3 has a day or two in it.
    expect(people[0]?.weeks).toEqual([...Array.from({ length: 10 }, () => false), true, true, false]);
  });

  it("holds a week with no program to the usual days, or two lifting or cardio days with none", () => {
    const days = ["2026-12-01", "2026-12-03", "2026-12-08", "2026-12-15", "2026-12-16", "2026-12-17"];
    const finished = (usualDays: number) =>
      weeksFinished({ days, liftDays: [], plan: { active: null, usualDays } }, [], { from: "2026-11-30", weeks: 3 });
    expect(finished(3)).toEqual([false, false, true]);
    expect(finished(0)).toEqual([true, false, true]);
  });
});

it("lists each new best with the one it beat", async () => {
  const { ana, ben } = await threeFriends(database);
  const { bests } = await board(ana);
  expect(bests.every((b) => b.e1rm_lb > b.was_lb && b.was_lb > 0)).toBe(true);
  expect(bests.map((b) => b.local_date)).toEqual(bests.map((b) => b.local_date).toSorted((a, b) => b.localeCompare(a)));
  // Ben's only friend is Ana, so Cy is not on his.
  expect((await board(ben)).people.map((p) => p.display_name)).toEqual(["Ben Oak", "Ana Hart"]);
});
