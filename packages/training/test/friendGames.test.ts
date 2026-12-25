import { describe, expect, test } from "vitest";
import { bingoCard, bingoRank, bingoStanding } from "../src/bingo.ts";
import type { BingoSquare } from "../src/bingo.ts";
import type { Effort } from "../src/gameEfforts.ts";
import { sunNow, sunSteps } from "../src/keepSunUp.ts";
import { headStarts } from "../src/milesScore.ts";
import { ballNow, canThrow, catchers } from "../src/passBall.ts";
import { legMetres, relayNow } from "../src/relay.ts";
import { tugPull, tugSide } from "../src/tugOfWar.ts";

const effort = (at: string, over: Partial<Effort> = {}): Effort => ({
  at,
  local_date: at.slice(0, 10),
  hour: Number(at.slice(11, 13)),
  lifted: false,
  sets: 0,
  cardio_s: 0,
  metres: 0,
  new_best: false,
  new_exercise: false,
  ...over,
});
const lift = (at: string, over: Partial<Effort> = {}) => effort(at, { lifted: true, sets: 12, ...over });

describe("passing the ball", () => {
  const start = "2026-12-14T00:00:00.000Z";
  const thrown = { by: "ana", to: "ben", at: "2026-12-15T18:00:00.000Z" };

  test("starts with whoever set it up and goes to whoever it was thrown to last", () => {
    expect(ballNow(["ana", "ben"], [], start)).toEqual({ holder: "ana", from: null, since: start });
    expect(ballNow(["ana", "ben", "cy"], [thrown], start)).toEqual({ holder: "ben", from: "ana", since: thrown.at });
  });

  test("goes back to who threw it when its holder leaves", () => {
    expect(ballNow(["ana", "cy"], [thrown], start)?.holder).toBe("ana");
    expect(ballNow([], [thrown], start)).toBeNull();
  });

  test("can be thrown on after a workout or 20 minutes of cardio since it came", () => {
    const ball = ballNow(["ana", "ben"], [thrown], start);
    if (ball === null) {
      throw new Error("someone holds it");
    }
    expect(canThrow(ball, [lift("2026-12-15T07:00:00.000Z")])).toBe(false);
    expect(canThrow(ball, [effort("2026-12-16T07:00:00.000Z", { cardio_s: 19 * 60 })])).toBe(false);
    expect(canThrow(ball, [effort("2026-12-16T07:00:00.000Z", { cardio_s: 20 * 60 })])).toBe(true);
    // Not straight back, unless there are only the two of them.
    expect(catchers(ball, ["ana", "ben", "cy"])).toEqual(["cy"]);
    expect(catchers(ball, ["ana", "ben"])).toEqual(["ana"]);
  });
});

describe("bingo", () => {
  test("deals the same card for the same challenge, a workout in the middle and nothing twice", () => {
    const cards = Array.from({ length: 50 }, (_, i) => bingoCard(`chl_${i}`));
    expect(bingoCard("chl_7")).toEqual(cards[7]);
    expect(cards.every((card) => card.length === 9 && new Set(card).size === 9 && card[4] === "workout")).toBe(true);
    expect(new Set(cards.map((card) => card.join())).size).toBeGreaterThan(45);
    expect(new Set(cards.flat()).size).toBe(13);
  });

  const card: BingoSquare[] = [
    "cardio_30",
    "back_to_back",
    "new_best",
    "weekend",
    "workout",
    "sets_15",
    "two_in_three",
    "three_workouts",
    "cardio_twice",
  ];

  test("ticks squares off in the order they were earned, and dates the first row", () => {
    // Tuesday, Wednesday and Friday lifting, then a Saturday ride.
    const week = [
      lift("2026-12-15T18:00:00.000Z"),
      lift("2026-12-16T18:00:00.000Z", { sets: 16 }),
      lift("2026-12-18T18:00:00.000Z"),
      effort("2026-12-19T10:00:00.000Z", { cardio_s: 1800 }),
    ];
    expect(bingoStanding(card, week.slice(0, 2)).squares).toEqual([1, 4, 5, 6]);
    expect(bingoStanding(card, week.slice(0, 2)).line).toBeNull();
    expect(bingoStanding(card, week)).toEqual({
      squares: [0, 1, 3, 4, 5, 6, 7],
      line: [1, 4, 7],
      line_at: "2026-12-18T18:00:00.000Z",
    });
  });

  test("ranks an earlier row over a later one, and any row over squares", () => {
    const early = { squares: [0, 1, 2], line: [0, 1, 2], line_at: "2026-12-17T10:00:00.000Z" };
    const late = { ...early, squares: [0, 1, 2, 3], line_at: "2026-12-18T10:00:00.000Z" };
    const none = { squares: [0, 1, 3, 5, 6, 8], line: null, line_at: null };
    expect(bingoRank(early)).toBeGreaterThan(bingoRank(late));
    expect(bingoRank(late)).toBeGreaterThan(bingoRank(none));
  });
});

/** Three workouts planned. */
const plan = (days: string[]) => ({ planned: 3, days });
const run = (at: string, metres: number) => effort(at, { metres });

describe("keeping the sun up", () => {
  const week = { from: "2026-12-14", to: "2026-12-20" };

  test("goes down on the third night with nobody training", () => {
    expect(sunNow([plan([]), plan([])], week, "2026-12-14")).toEqual({
      height: 0.7,
      by_morning: 0.467,
      lift: 0.167,
      set_on: null,
    });
    expect(sunNow([plan([]), plan([])], week, "2026-12-20").set_on).toBe("2026-12-16");
  });

  test("stays up when most of the plan is done", () => {
    const ana = plan(["2026-12-14", "2026-12-16", "2026-12-18"]);
    const ben = plan(["2026-12-15", "2026-12-17"]);
    const end = sunNow([ana, ben], week, "2026-12-21");
    expect(end.set_on).toBeNull();
    expect(end.height).toBeGreaterThan(0);
    expect(end.by_morning).toBe(end.height);
  });

  test("lifts nothing for workouts past someone's own plan", () => {
    const keen = { planned: 1, days: ["2026-12-14", "2026-12-15", "2026-12-16"] };
    const once = { planned: 1, days: ["2026-12-14"] };
    expect(sunNow([keen], week, "2026-12-16")).toEqual(sunNow([once], week, "2026-12-16"));
  });

  test("asks for no more than the plans of a long one can lift", () => {
    const { sink, lift: each } = sunSteps(27, 24);
    expect(24 * each * 0.7).toBeCloseTo(sink * 27 - 0.7, 5);
  });
});

describe("a relay", () => {
  test("cuts a leg to each usual week, a mile at least", () => {
    expect(legMetres(16_000, 7, 3)).toBe(5300);
    expect(legMetres(null, 7, 3)).toBe(1700);
    expect(legMetres(1000, 7, 3)).toBeCloseTo(1609.344);
  });

  test("counts only what is run with the baton, and ends at the flag", () => {
    const ana = { id: "ana", leg_m: 5000, efforts: [run("2026-12-15T08:00:00.000Z", 6000)] };
    const early = run("2026-12-15T07:00:00.000Z", 9000);
    const ben = { id: "ben", leg_m: 4000, efforts: [early, run("2026-12-16T08:00:00.000Z", 3000)] };
    const on = relayNow([ana, ben, { id: "cy", leg_m: 2000, efforts: [early] }]);
    expect(on.legs.map((leg) => [leg.id, leg.metres, leg.baton])).toEqual([
      ["ana", 5000, false],
      ["ben", 3000, true],
      ["cy", 0, false],
    ]);
    expect(on.finished_at).toBeNull();
    expect(relayNow([ana]).finished_at).toBe("2026-12-15T08:00:00.000Z");
  });
});

describe("two sides and a head start", () => {
  test("pulls with a side's average", () => {
    const scores = [300, 100, 150].map((score, place) => ({ score, side: tugSide(place) }));
    expect(tugPull(scores, 0)).toBe(225);
    expect(tugPull(scores, 1)).toBe(100);
    expect(tugPull([], 1)).toBe(0);
  });

  test("starts each person ahead by the gap between their usual weeks", () => {
    expect(headStarts([16_000, 9600], 7)).toEqual([0, 6400]);
    expect(headStarts([16_000, null], 14)).toEqual([0, 22_000]);
  });
});
