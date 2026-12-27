import { describe, expect, test } from "vitest";
import { challengeTrophy } from "../src/challengeTrophies.ts";
import { dealt } from "../src/dealt.ts";
import { deckFor } from "../src/deckOfCards.ts";
import type { Exposure } from "../src/exposures.ts";
import { fastestMile } from "../src/fastestMile.ts";
import { firstToRank, towards } from "../src/firstTo.ts";
import { mostReps } from "../src/mostReps.ts";
import type { RunInput } from "../src/runRecords.ts";

const MILE = 1609.344;

const run = (metres: number, seconds: number | null, splits: RunInput["splits"] = []): RunInput => ({
  local_date: "2026-12-15",
  metres,
  seconds,
  splits,
});

const day = (...sets: [number, number][]): Exposure => ({
  exercise_id: "bench-press",
  local_date: "2026-12-15",
  week_of: "2026-12-14",
  e1rm_lb: null,
  e1rm_set: null,
  top_set: null,
  tonnage_lb: 0,
  hard_sets: 0,
  sets: sets.map(([load, reps]) => ({ load_lb: load, reps, rpe: null })),
  unrated_sets: 0,
  prs: [],
});

describe("first to a number", () => {
  const morning = "2026-12-15T08:00:00.000Z";
  const noon = "2026-12-15T12:00:00.000Z";
  const night = "2026-12-15T22:00:00.000Z";

  test("adds goes up in the order they were done, not the order they arrived", () => {
    const steps = [
      { at: night, amount: 30 },
      { at: morning, amount: 60 },
      { at: noon, amount: 40 },
    ];
    expect(towards(100, steps)).toEqual({ total: 130, reached_at: noon });
    expect(towards(131, steps)).toEqual({ total: 130, reached_at: null });
    expect(towards(100, [])).toEqual({ total: 0, reached_at: null });
  });

  test("puts getting there above any total, and earlier above later", () => {
    const [early, late, short] = [
      { total: 100, reached_at: morning },
      { total: 140, reached_at: night },
      { total: 99, reached_at: null },
    ].map(firstToRank);
    expect(early).toBeGreaterThan(late ?? 0);
    expect(late).toBeGreaterThan(short ?? 0);
  });
});

describe("a deck of cards", () => {
  test("is the same for the same challenge, and shuffled differently for another", () => {
    expect(deckFor("chl_1", 52)).toEqual(deckFor("chl_1", 52));
    expect(deckFor("chl_1", 52)).not.toEqual(deckFor("chl_2", 52));
  });

  test("holds every card once, aces 11 and faces 10, for 380 reps", () => {
    const deck = deckFor("chl_1", 52);
    expect(new Set(deck.map(({ suit, rank }) => `${suit}${rank}`)).size).toBe(52);
    expect(deck.reduce((sum, card) => sum + card.reps, 0)).toBe(380);
    const reps = (rank: number) => deck.find((card) => card.rank === rank)?.reps;
    expect([1, 2, 10, 11, 13].map(reps)).toEqual([11, 2, 10, 10, 10]);
  });

  test("cut to a quarter or a half, still shares its cards between the suits", () => {
    for (const size of [13, 26]) {
      const deck = deckFor("chl_1", size);
      const counts = ["hearts", "spades", "diamonds", "clubs"].map((s) => deck.filter((c) => c.suit === s).length);
      expect(deck).toHaveLength(size);
      expect(new Set(deck.map(({ suit, rank }) => `${suit}${rank}`)).size).toBe(size);
      expect(Math.max(...counts) - Math.min(...counts)).toBe(1);
    }
  });

  test("never deals more than there is", () => {
    expect(new Set(dealt([1, 2], "x", 5))).toEqual(new Set([1, 2]));
  });
});

describe("the fastest mile", () => {
  test("is the quickest mile split, or the whole run's pace without splits", () => {
    const splits = [
      { metres: MILE, seconds: 480 },
      { metres: MILE, seconds: 441 },
      { metres: 400, seconds: 130 },
    ];
    expect(fastestMile([run(MILE * 2 + 400, 1051, splits)])).toBe(441);
    expect(fastestMile([run(MILE * 2, 960)])).toBe(480);
  });

  test("reads a mile across kilometre splits", () => {
    const splits = [300, 270, 280].map((seconds) => ({ metres: 1000, seconds }));
    expect(fastestMile([run(3000, 850, splits)])).toBe(Math.round((550 / 2000) * MILE));
  });

  test("needs a mile, with a time", () => {
    expect(fastestMile([run(1200, 200), run(MILE * 3, null)])).toBeNull();
    expect(fastestMile([])).toBeNull();
  });
});

describe("most reps at a weight", () => {
  test("is the best single set at the weight or heavier, never a lighter one", () => {
    expect(mostReps([day([95, 25], [135, 11]), day([135, 9], [145, 12])], 135)).toBe(12);
    expect(mostReps([day([95, 25])], 135)).toBeNull();
  });

  test("counts 60 kg as 135 lb, the nearest a kilogram gym can load", () => {
    expect(mostReps([day([60 * 2.204622, 14])], 135)).toBe(14);
    expect(mostReps([day([130, 14])], 135)).toBeNull();
  });
});

describe("the trophy a won challenge leaves on the leaderboard", () => {
  const week = { kind: "week", outcome: "won", rematch: true, trained: 4, planned: 4 } as const;
  test("is one for a win, whatever else it earned", () => {
    expect(challengeTrophy(week)).toBe("week_won");
    expect(challengeTrophy({ kind: "deck", outcome: "won", rematch: false })).toBe("deck_won");
    expect(challengeTrophy({ kind: "season", outcome: "won", rematch: false })).toBe("season_champion");
  });
  test("is none for a loss with the plan kept, or one week of a league", () => {
    expect(challengeTrophy({ ...week, outcome: "lost" })).toBeNull();
    expect(challengeTrophy({ ...week, kind: "league_week" })).toBeNull();
  });
});
