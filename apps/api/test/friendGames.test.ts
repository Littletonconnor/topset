// The games between friends with nothing to tap, played through the API's own
// services: a bingo card, the sun and a relay, and a head start on the trail.
import type { ChallengeSpec } from "@topset/schema/challenges.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { startChallenge } from "../src/services/friendChallengeStart.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { WEDNESDAY, at, game, gameSpec, lift, result, seen, threeFriends } from "./playedGame.ts";

let database: TestDatabase;

beforeAll(async () => {
  database = await createTestDatabase();
});

afterAll(async () => {
  await database.drop();
});

describe("bingo", () => {
  it("deals everyone the same card and ticks it from what they log", async () => {
    const { ana, ben, id } = await game(database, "bingo", { playing_for: "Coffee" });
    await lift(database, ben, "2026-12-16T10:00:00.000Z");
    const mine = await seen(database, WEDNESDAY, { who: ana, id });
    expect([mine.card?.length, mine.card?.[4], mine.playing_for]).toEqual([9, "workout", "Coffee"]);
    expect((await seen(database, WEDNESDAY, { who: ben, id })).card).toEqual(mine.card);
    const squares = mine.members.map((m) => [m.display_name, m.squares?.includes(4)]);
    expect(squares).toEqual([
      ["Ana Hart", false],
      ["Ben Oak", true],
      ["Cy Moss", false],
    ]);
    expect((await result(database, { who: ana, id })).won).toEqual(["Ben Oak"]);
  });
});

describe("keep the sun up", () => {
  it("rises with anyone's workout, and ends for everyone the day it goes down", async () => {
    const { ana, ben, id } = await game(database, "sun");
    const before = await seen(database, "2026-12-15T15:00:00Z", { who: ana, id });
    await lift(database, ben, "2026-12-15T16:00:00.000Z");
    const after = await seen(database, "2026-12-15T20:00:00Z", { who: ana, id });
    expect(after.sun?.height).toBeGreaterThan(before.sun?.height ?? 1);
    expect(after.members.map((m) => m.trained)).toEqual([0, 1, 0]);
    const over = await result(database, { who: ana, id });
    expect([over.won, (over.to ?? "") < "2026-12-21"]).toEqual([[], true]);
  });
});

describe("a relay", () => {
  it("gives the baton to whoever joined first, with a leg cut to their usual week", async () => {
    const { ana, id } = await game(database, "relay");
    const { members } = await seen(database, WEDNESDAY, { who: ana, id });
    expect(members.map((m) => [m.display_name, m.baton, (m.leg_m ?? 0) >= 1609])).toEqual([
      ["Ana Hart", true, true],
      ["Ben Oak", false, true],
      ["Cy Moss", false, true],
    ]);
  });
});

describe("a head start", () => {
  it("lets whoever runs least begin furthest along", async () => {
    const { ana, id } = await game(database, "miles", { head_start: true });
    const { head_start: on, members } = await seen(database, WEDNESDAY, { who: ana, id });
    expect(on).toBe(true);
    expect(members.every((m) => m.head_start_m !== null)).toBe(true);
    expect(Math.min(...members.map((m) => m.head_start_m ?? -1))).toBe(0);
  });
});

describe("the days a game takes", () => {
  it("refuses one too short to play, or with no dates", async () => {
    const { ana, ben } = await threeFriends(database);
    const start = async (over: Partial<ChallengeSpec>) =>
      startChallenge(at(database, WEDNESDAY), ana, { ...gameSpec("sun", [ben]), ...over });
    expect((await start({ ends_on: "2026-12-18" }))?.error.message).toBe("This challenge needs at least 5 days.");
    expect((await start({ starts: "now", starts_on: null, ends_on: null }))?.error.code).toBe("invalid_input");
  });
});
