import { describe, expect, test } from "vitest";
import type { DueFacts } from "./homeDue.ts";
import { dueItems, stageOf, weekdayOf } from "./homeDue.ts";

const base: DueFacts = {
  today: "2026-12-16",
  cadences: ["weekly", "end_of_block"],
  plannedDays: ["mon", "wed", "fri"],
  block: { start: "2026-11-30", weeks: 8, deload_weeks: [4] },
  firstTrained: "2026-11-30",
  startedToday: false,
  finishedSinceLastAsk: false,
  mine: [],
  localDateOf: (at) => at.toISOString().slice(0, 10),
};

describe("what is due", () => {
  test("weekly is due until a check-in this week", () => {
    expect(dueItems(base).map((item) => item.cadence)).toEqual(["weekly"]);
    const done = {
      ...base,
      mine: [{ series: "weekly_check_in" as const, updatedAt: new Date("2026-12-14T09:00:00Z") }],
    };
    expect(dueItems(done)).toEqual([]);
  });

  test("a new lifter has no weekly or monthly check-in for the time before they trained", () => {
    const facts = { ...base, cadences: ["weekly" as const, "monthly" as const] };
    expect(dueItems({ ...facts, firstTrained: null })).toEqual([]);
    // First workout this week and this month: last week and last month had none.
    expect(dueItems({ ...facts, firstTrained: "2026-12-15" })).toEqual([]);
    expect(dueItems({ ...facts, firstTrained: "2026-12-07" }).map((item) => item.cadence)).toEqual(["weekly"]);
  });

  test("before training only on a planned day that hasn't started", () => {
    const facts = { ...base, cadences: ["before_training" as const] };
    expect(weekdayOf("2026-12-16")).toBe("wed");
    expect(dueItems(facts).map((item) => item.series)).toEqual(["before_training"]);
    expect(dueItems({ ...facts, startedToday: true })).toEqual([]);
    expect(dueItems({ ...facts, today: "2026-12-17" })).toEqual([]);
  });

  test("end of block once its last day has passed", () => {
    const ended = { ...base, cadences: ["end_of_block" as const], today: "2027-01-25" };
    expect(dueItems(ended).map((item) => item.cadence)).toEqual(["end_of_block"]);
  });

  test("a cadence the lifter turned off is never due", () => {
    expect(dueItems({ ...base, cadences: [] })).toEqual([]);
  });
});

describe("lifter stage", () => {
  test("beginner, building, advanced", () => {
    expect(stageOf("new", 80)).toBe("beginner");
    expect(stageOf("intermediate", 5)).toBe("beginner");
    expect(stageOf("intermediate", 40)).toBe("building");
    expect(stageOf("advanced", 40)).toBe("advanced");
  });
});

describe("a block that starts on a Sunday", () => {
  test("the weekly check-in follows the program's week", () => {
    const facts = { ...base, today: "2026-12-22", block: { start: "2026-12-13", weeks: 6, deload_weeks: [] } };
    expect(dueItems(facts).map((item) => item.why)).toEqual(["Last week ended 2026-12-19 and has no check-in."]);
    const done = {
      ...facts,
      mine: [{ series: "weekly_check_in" as const, updatedAt: new Date("2026-12-20T09:00:00Z") }],
    };
    expect(dueItems(done)).toEqual([]);
  });
});
