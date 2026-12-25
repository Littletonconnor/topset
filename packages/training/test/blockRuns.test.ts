import { describe, expect, test } from "vitest";
import { blockRuns, isEasyDay, runOf, runWeek, runWeekStart, weekFirstDay } from "../src/blockRuns.ts";

// Started Monday 2 November, stopped Wednesday 18 November in week 3, picked week 3 up again Thursday 10 December.
const runs = blockRuns("2026-11-02", [{ stopped_on: "2026-11-18", resumed_on: "2026-12-10", week: 3 }]);

describe("blockRuns", () => {
  test("a program that never stopped is one run from its first day", () => {
    expect(blockRuns("2026-11-02")).toEqual([{ from: "2026-11-02", week: 1, until: null, easy: false }]);
  });

  test("a date before the first day or while stopped is in no run", () => {
    expect(runOf(runs, "2026-11-01")).toBeNull();
    expect(runOf(runs, "2026-11-19")).toBeNull();
    expect(runOf(runs, "2026-12-09")).toBeNull();
  });

  test("the stop day still counts in its week, and the resumed week starts the day it resumed", () => {
    const before = runOf(runs, "2026-11-18");
    const after = runOf(runs, "2026-12-16");
    expect(before === null ? null : runWeek(before, "2026-11-18")).toBe(3);
    expect(before === null ? null : runWeekStart(before, "2026-11-18")).toBe("2026-11-16");
    expect(after === null ? null : runWeek(after, "2026-12-16")).toBe(3);
    expect(after === null ? null : runWeekStart(after, "2026-12-16")).toBe("2026-12-10");
    expect(after === null ? null : runWeek(after, "2026-12-17")).toBe(4);
  });

  test("a week's first day comes from the latest run that holds it", () => {
    expect(weekFirstDay(runs, 2)).toBe("2026-11-09");
    expect(weekFirstDay(runs, 3)).toBe("2026-12-10");
    expect(weekFirstDay(runs, 5)).toBe("2026-12-24");
  });

  test("an easy week is the first of its run, and only that one", () => {
    const back = blockRuns("2026-11-02", [{ stopped_on: "2026-11-18", resumed_on: "2026-12-28", week: 2, easy: true }]);
    expect(isEasyDay(back, "2026-11-10")).toBe(false);
    expect(isEasyDay(back, "2026-12-28")).toBe(true);
    expect(isEasyDay(back, "2027-01-03")).toBe(true);
    expect(isEasyDay(back, "2027-01-04")).toBe(false);
  });
});
