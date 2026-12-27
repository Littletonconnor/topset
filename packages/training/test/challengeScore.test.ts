import { describe, expect, test } from "vitest";
import {
  duelScore,
  goalReached,
  groupOutcomes,
  outcomes,
  planPoints,
  seasonPoints,
  usualGainPct,
  usualMonthlyGain,
} from "../src/challengeScore.ts";
import { trophiesOf } from "../src/challengeTrophies.ts";
import { headToHead } from "../src/headToHead.ts";
import type { Exposure, WorkSet } from "../src/exposures.ts";

const exposure = (local_date: string, sets: WorkSet[]): Exposure => ({
  exercise_id: "back-squat",
  local_date,
  week_of: local_date,
  e1rm_lb: null,
  e1rm_set: null,
  top_set: null,
  tonnage_lb: 0,
  hard_sets: 0,
  sets,
  unrated_sets: 0,
  prs: [],
});
const set = (load_lb: number, reps: number, rpe: number | null): WorkSet => ({ load_lb, reps, rpe });

describe("planPoints", () => {
  test.each([
    [3, 3, 300],
    [4, 5, 240],
    [6, 5, 300],
    [0, 4, 0],
    [2, 3, 200],
    [1, 0, 0],
  ])("%i of %i scores %i", (trained, planned, expected) => {
    expect(planPoints(trained, planned)).toBe(expected);
  });
});

describe("groupOutcomes", () => {
  test.each([
    [
      [300, 120, 300],
      ["won", "lost", "won"],
    ],
    [
      [1.9, 3.2, 0],
      ["lost", "won", "lost"],
    ],
    [
      [0, 0, 0],
      ["tied", "tied", "tied"],
    ],
  ])("%j ends %j", (scores, expected) => {
    expect(groupOutcomes(scores)).toEqual(expected);
  });
});

describe("duels", () => {
  test("the usual gain follows the level, or how long the lift has been logged", () => {
    expect(usualMonthlyGain("beginner", 0)).toBe(2.5);
    expect(usualMonthlyGain("elite", 40)).toBe(0.25);
    expect(usualMonthlyGain(null, 3)).toBe(1.25);
    expect(usualMonthlyGain(null, 9)).toBe(1);
    expect(usualGainPct("intermediate", 20, 8.7)).toBeCloseTo(2, 5);
    expect(usualGainPct("beginner", 0, 0)).toBeCloseTo(2.5 / 4.35, 5);
  });
  test("an advanced lifter's smaller gain can beat a beginner's bigger one", () => {
    const advanced = duelScore(
      { startLb: 400, level: "advanced", monthsLogged: 30 },
      [exposure("2026-12-15", [set(371, 3, 9)])],
      4,
    );
    const beginner = duelScore(
      { startLb: 100, level: "beginner", monthsLogged: 2 },
      [exposure("2026-12-15", [set(92, 5, 9)])],
      4,
    );
    expect(advanced.gainPct).toBeLessThan(beginner.gainPct);
    expect(advanced.pace).toBeGreaterThan(beginner.pace);
  });
  test("sets easier than RPE 8 and drops below the start count as no gain", () => {
    const side = { startLb: 300, level: "intermediate" as const, monthsLogged: 12 };
    expect(duelScore(side, [exposure("2026-12-15", [set(300, 5, 7)])], 4)).toEqual({ gainPct: 0, pace: 0 });
    expect(duelScore(side, [exposure("2026-12-15", [set(200, 5, 9)])], 4)).toEqual({ gainPct: 0, pace: 0 });
  });
});

describe("results", () => {
  test("the top score wins, a shared top ties", () => {
    expect(outcomes([300, 240])).toEqual(["won", "lost"]);
    expect(outcomes([300, 300, 100])).toEqual(["tied", "tied", "lost"]);
  });
  test("a season counts each member's best 10 of 12 weeks", () => {
    expect(seasonPoints([0, 0, ...Array<number>(10).fill(300)])).toBe(3000);
    expect(seasonPoints([100, 200])).toBe(300);
  });
  test("a goal is met when every planned day was trained", () => {
    expect(goalReached(40, 40)).toBe(true);
    expect(goalReached(39, 40)).toBe(false);
    expect(goalReached(0, 0)).toBe(false);
  });
});

describe("trophies and the record", () => {
  test("a win earns its kind's trophy, and a won rematch adds one", () => {
    expect(trophiesOf({ kind: "week", outcome: "won", rematch: false })).toEqual(["week_won"]);
    expect(trophiesOf({ kind: "duel", outcome: "won", rematch: true })).toEqual(["duel_won", "rematch_won"]);
    expect(trophiesOf({ kind: "goal", outcome: "won", rematch: false })).toEqual(["goal_reached"]);
    expect(trophiesOf({ kind: "miles", outcome: "won", rematch: false })).toEqual(["miles_won"]);
    expect(trophiesOf({ kind: "minutes", outcome: "won", rematch: false })).toEqual(["cardio_won"]);
    expect(trophiesOf({ kind: "miles_goal", outcome: "won", rematch: false })).toEqual(["miles_goal_reached"]);
    expect(trophiesOf({ kind: "miles_race", outcome: "won", rematch: false })).toEqual(["miles_race_won"]);
    expect(trophiesOf({ kind: "miles_week", outcome: "won", rematch: false })).toEqual([]);
  });
  test("a week together kept by both earns Plan kept and Week together, never a rematch win", () => {
    const both = { kind: "both", outcome: "won", rematch: true, trained: 3, planned: 3 } as const;
    expect(trophiesOf(both)).toEqual(["plan_kept", "week_together"]);
    expect(headToHead([both])).toEqual({ won: 0, lost: 0, tied: 0 });
  });
  test("every planned day of a week trained keeps the plan, win or lose, listed first", () => {
    const kept = { trained: 4, planned: 4 };
    expect(trophiesOf({ kind: "week", outcome: "lost", rematch: false, ...kept })).toEqual(["plan_kept"]);
    expect(trophiesOf({ kind: "league_week", outcome: "won", rematch: false, ...kept })).toEqual([
      "plan_kept",
      "league_week",
    ]);
    expect(trophiesOf({ kind: "week", outcome: "won", rematch: false, trained: 5, planned: 4 })).toEqual([
      "plan_kept",
      "week_won",
    ]);
    expect(trophiesOf({ kind: "week", outcome: "lost", rematch: false, trained: 3, planned: 4 })).toEqual([]);
    expect(trophiesOf({ kind: "goal", outcome: "won", rematch: false, ...kept })).toEqual(["goal_reached"]);
    expect(trophiesOf({ kind: "week", outcome: "lost", rematch: false, trained: null, planned: null })).toEqual([]);
  });
  test("a tie earns nothing, except a shared top in a league week", () => {
    expect(trophiesOf({ kind: "week", outcome: "tied", rematch: false })).toEqual([]);
    expect(trophiesOf({ kind: "league_week", outcome: "tied", rematch: false })).toEqual(["league_week"]);
    expect(trophiesOf({ kind: "season", outcome: "lost", rematch: false })).toEqual([]);
  });
  test("the record counts weeks, duels and miles duels only", () => {
    expect(
      headToHead([
        { kind: "week", outcome: "won" },
        { kind: "duel", outcome: "lost" },
        { kind: "week", outcome: "tied" },
        { kind: "league_week", outcome: "won" },
        { kind: "goal", outcome: "won" },
        { kind: "miles", outcome: "won" },
        { kind: "miles_goal", outcome: "won" },
      ]),
    ).toEqual({ won: 2, lost: 1, tied: 1 });
  });
});
