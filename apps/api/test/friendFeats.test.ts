// The challenges named after the feat that wins them, played through the API's
// own services: first to 100 push-ups, a hang, a deck, reps at a weight, a mile
// and first to a distance.
import type { ChallengePlay } from "@topset/schema/challengeGames.ts";
import type { ChallengeSpec } from "@topset/schema/challenges.ts";
import type { ChallengeID } from "@topset/schema/ids.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { devToken } from "../src/services/auth.ts";
import type { Caller } from "../src/services/caller.ts";
import { getChallenges } from "../src/services/friendChallengeReads.ts";
import { playChallenge } from "../src/services/friendGamePlay.ts";
import { startChallenge } from "../src/services/friendChallengeStart.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { WEDNESDAY, at, game, gameSpec, logSet, result, seen, threeFriends } from "./playedGame.ts";
import { serveApp } from "./serve.ts";
import type { Served } from "./serve.ts";

const MILE = 1609.344;
let database: TestDatabase;
let served: Served;

beforeAll(async () => {
  database = await createTestDatabase();
  served = await serveApp({ ...database.deps, now: () => new Date(WEDNESDAY) });
});

afterAll(async () => {
  await served.close();
  await database.drop();
});

interface Told {
  readonly who: Caller;
  readonly id: ChallengeID;
}

/** Sends a go as Wednesday evening's phone does. */
const go = async ({ who, id }: Told, play: ChallengePlay) => playChallenge(at(database, WEDNESDAY), who, { id, play });
const add = (reps: number, time: string) => ({ kind: "add", reps, at: time }) as const;
const timed = (kind: "hang" | "deck", seconds: number, hour: number) =>
  ({ kind, seconds, at: `2026-12-16T${hour}:00:00.000Z` }) as const;
/** By name: the members come in whatever order the database keeps them. */
const scores = async (told: Told) =>
  (await seen(database, WEDNESDAY, told)).members
    .toSorted((a, b) => a.display_name.localeCompare(b.display_name))
    .map((m) => [m.display_name.split(" ")[0], m.score]);

describe("first to 100 push-ups", () => {
  it("adds goes up, counts one sent twice once, and ends when someone gets there", async () => {
    const { ana, ben, id } = await game(database, "push_ups", { target: 100 });
    const [mine, his] = [
      { who: ana, id },
      { who: ben, id },
    ];
    expect(await go(mine, add(60, "2026-12-16T10:00:00.000Z"))).toBeNull();
    expect(await go(mine, add(60, "2026-12-16T10:00:00.000Z"))).toBeNull();
    expect(await go(his, add(100, "2026-12-16T12:00:00.000Z"))).toBeNull();
    expect(await scores(mine)).toEqual([
      ["Ana", 60],
      ["Ben", 100],
      ["Cy", 0],
    ]);
    const { first, target } = await seen(database, WEDNESDAY, mine);
    expect([first?.id, first?.at, target]).toEqual([ben.athleteId, "2026-12-16T12:00:00.000Z", 100]);
    // Too late to catch Ben, but a go done before his and sent after still counts.
    expect((await go(mine, add(50, "2026-12-16T13:00:00.000Z")))?.error.message).toBe("Someone got there first.");
    expect(await go(mine, add(40, "2026-12-16T11:00:00.000Z"))).toBeNull();
    expect((await seen(database, WEDNESDAY, mine)).first?.id).toBe(ana.athleteId);
    expect(await result(database, mine)).toEqual({ to: "2026-12-16", won: ["Ana Hart"] });
  });

  it("counts a go done in time and sent the morning after, over a result already in", async () => {
    const { ana, ben, id } = await game(database, "push_ups", { target: 100 });
    expect(await go({ who: ben, id }, add(60, "2026-12-16T12:00:00.000Z"))).toBeNull();
    const past = async (iso: string) => (await getChallenges(at(database, iso), ana)).past[0]?.members[0]?.display_name;
    expect(await past("2026-12-22T13:00:00Z")).toBe("Ben Oak");
    const late = { id, play: add(70, "2026-12-21T20:00:00.000Z") };
    expect(await playChallenge(at(database, "2026-12-22T14:00:00Z"), ana, late)).toBeNull();
    expect(await past("2026-12-22T14:00:00Z")).toBe("Ana Hart");
    const tooLate = { id, play: add(90, "2026-12-21T21:00:00.000Z") };
    expect((await playChallenge(at(database, "2026-12-23T14:00:00Z"), ben, tooLate))?.error.code).toBe("not_found");
  });

  it("takes back only your own go", async () => {
    const { ana, ben, id } = await game(database, "push_ups", { target: 100 });
    const when = "2026-12-16T10:00:00.000Z";
    await go({ who: ana, id }, add(20, when));
    expect(await go({ who: ben, id }, { kind: "undo", at: when })).toBeNull();
    expect((await scores({ who: ana, id }))[0]).toEqual(["Ana", 20]);
    expect(await go({ who: ana, id }, { kind: "undo", at: when })).toBeNull();
    expect((await scores({ who: ana, id }))[0]).toEqual(["Ana", 0]);
  });

  it("refuses a go outside its days, in the future or for another challenge", async () => {
    const { ana, id } = await game(database, "push_ups", { target: 100 });
    const told = { who: ana, id };
    const refusal = async (play: ChallengePlay) => (await go(told, play))?.error.message;
    expect(await refusal(add(10, "2026-12-10T10:00:00.000Z"))).toBe("That go is outside the challenge's days.");
    expect(await refusal(add(10, "2026-12-16T21:00:00.000Z"))).toBe("That go is in the future.");
    expect(await refusal({ kind: "hang", seconds: 10, at: "2026-12-16T10:00:00.000Z" })).toBe(
      "That isn't how this challenge is played.",
    );
  });
});

describe("the longest hang and a deck of cards", () => {
  it("counts everyone's best go: the most seconds hanging, the fewest through the deck", async () => {
    const hang = await game(database, "hang");
    await go({ who: hang.ana, id: hang.id }, timed("hang", 58, 10));
    await go({ who: hang.ana, id: hang.id }, timed("hang", 41, 11));
    await go({ who: hang.ben, id: hang.id }, timed("hang", 44, 10));
    expect(await scores({ who: hang.ana, id: hang.id })).toEqual([
      ["Ana", 58],
      ["Ben", 44],
      ["Cy", null],
    ]);
    expect((await result(database, { who: hang.ana, id: hang.id })).won).toEqual(["Ana Hart"]);

    const deck = await game(database, "deck", { target: 26 });
    await go({ who: deck.ana, id: deck.id }, timed("deck", 900, 10));
    await go({ who: deck.ben, id: deck.id }, timed("deck", 960, 10));
    await go({ who: deck.ben, id: deck.id }, timed("deck", 840, 12));
    const mine = await seen(database, WEDNESDAY, { who: deck.ana, id: deck.id });
    expect(mine.deck).toHaveLength(26);
    expect((await seen(database, WEDNESDAY, { who: deck.ben, id: deck.id })).deck).toEqual(mine.deck);
    expect((await result(database, { who: deck.ana, id: deck.id })).won).toEqual(["Ben Oak"]);
  });
});

describe("the ones read from workouts", () => {
  it("counts the best single set at the weight", async () => {
    const { ana, ben, id } = await game(database, "most_reps", { exercise_id: "barbell-bench-press", load_lb: 135 });
    await logSet(database, ana, { exercise: "barbell-bench-press", load_lb: 135, reps: 11 });
    await logSet(database, ben, { exercise: "barbell-bench-press", load_lb: 95, reps: 25 });
    expect((await scores({ who: ana, id })).slice(0, 2)).toEqual([
      ["Ana", 11],
      ["Ben", null],
    ]);
    expect((await result(database, { who: ana, id })).won).toEqual(["Ana Hart"]);
  });

  it("counts the fastest mile of a run", async () => {
    const { ana, ben, id } = await game(database, "fastest_mile");
    await logSet(database, ana, { exercise: "outdoor-run", distance_m: MILE * 2, duration_s: 960 });
    await logSet(database, ben, { exercise: "outdoor-run", distance_m: MILE, duration_s: 470 });
    expect((await scores({ who: ana, id })).slice(0, 2)).toEqual([
      ["Ana", 480],
      ["Ben", 470],
    ]);
    expect((await result(database, { who: ana, id })).won).toEqual(["Ben Oak"]);
  });

  it("ends the day someone covers the distance", async () => {
    const { ana, id } = await game(database, "first_miles", { goal_m: MILE * 3 });
    await logSet(database, ana, { exercise: "outdoor-run", distance_m: MILE * 2, duration_s: 1200 });
    expect((await seen(database, WEDNESDAY, { who: ana, id })).first).toBeNull();
    await logSet(database, ana, { exercise: "walk", distance_m: MILE * 2, duration_s: 2400 });
    const { first, goal_m: goal } = await seen(database, WEDNESDAY, { who: ana, id });
    expect([first?.id, goal]).toEqual([ana.athleteId, MILE * 3]);
    expect(await result(database, { who: ana, id })).toEqual({ to: "2026-12-16", won: ["Ana Hart"] });
  });
});

describe("starting one", () => {
  it("needs what it is to", async () => {
    const { ana, ben } = await threeFriends(database);
    const start = async (kind: ChallengeSpec["kind"], over: Partial<ChallengeSpec> = {}) =>
      (await startChallenge(at(database, WEDNESDAY), ana, { ...gameSpec(kind, [ben]), ...over }))?.error.code;
    expect(await start("push_ups")).toBe("invalid_input");
    expect(await start("deck", { target: 20 })).toBe("invalid_input");
    expect(await start("most_reps", { exercise_id: "barbell-bench-press" })).toBe("invalid_input");
    expect(await start("most_reps", { exercise_id: "plank", load_lb: 45 })).toBe("not_allowed");
    expect(await start("first_miles")).toBe("invalid_input");
    expect(await start("first_miles", { goal_m: 16_093 })).toBeUndefined();
  });

  it("is hidden from an app that doesn't know it", async () => {
    const { ana, id } = await game(database, "hang");
    const read = async (knows: string) => {
      const headers = { authorization: `Bearer ${devToken(ana.athleteId)}`, "X-Topset-Knows": knows };
      return (await fetch(`${served.url}/v1/friends/challenges`, { headers })).text();
    };
    expect(await read("minutes,several,games,feats")).toContain(id);
    expect(await read("minutes,several,games")).not.toContain(id);
  });
});
