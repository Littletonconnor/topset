import { describe, expect, test } from "vitest";
import { ProgramDay, ProgramSpec } from "@topset/schema/program.ts";
import { nextUndone, plannedDays, plannedOn } from "./plan.ts";
import { programErrors } from "./programChecks.ts";

const squat = { slot_key: "s.1", exercise_id: "back-squat", sets: 3, reps: null, target: { kind: "rpe" } };

const day = (key: string, weekday: ProgramDay["weekday"]): ProgramDay =>
  ProgramDay.parse({ day_key: key, name: key, weekday, prescriptions: [squat] });

const spec = (startOn: string): ProgramSpec =>
  ProgramSpec.parse({
    name: "Split",
    goal: "muscle",
    weeks: 4,
    start_on: startOn,
    days: [{ name: "Day 1", weekday: "sun", prescriptions: [squat] }],
  });

// Sunday 13 December 2026: the split's day 1 is that Sunday.
const sundayStart = {
  version: { days: [day("day-1", "sun"), day("day-2", "tue"), day("day-3", "thu")], weeks: 2, deload: null },
  block: { start: "2026-12-13", weeks: 2, deload_weeks: [] },
};

describe("a program that starts on a Sunday", () => {
  test("weeks run Sunday to Saturday, day 1 on the first day", () => {
    const days = plannedDays(sundayStart, { from: "2026-12-07", to: "2026-12-31" });
    expect(days.map((d) => [d.date, d.dayKey, d.week])).toEqual([
      ["2026-12-13", "day-1", 1],
      ["2026-12-15", "day-2", 1],
      ["2026-12-17", "day-3", 1],
      ["2026-12-20", "day-1", 2],
      ["2026-12-22", "day-2", 2],
      ["2026-12-24", "day-3", 2],
    ]);
  });

  test("a day without a weekday falls on its week's first day", () => {
    const loose = { ...sundayStart, version: { ...sundayStart.version, days: [day("any", null)] } };
    expect(plannedDays(loose, { from: "2026-12-13", to: "2026-12-26" }).map((d) => d.date)).toEqual([
      "2026-12-13",
      "2026-12-20",
    ]);
    expect(plannedOn(sundayStart, 2, "day-2")).toBe("2026-12-22");
  });

  test("a start date of today is valid; one that has passed is not", () => {
    const context = { today: "2026-12-13", equipment: null };
    expect(programErrors(spec("2026-12-13"), [], context)).toEqual([]);
    expect(programErrors(spec("2026-12-16"), [], context)).toEqual([]);
    expect(programErrors(spec("2026-12-12"), [], context).map((f) => f.code)).toEqual(["start_in_past"]);
  });
});

describe("the next session", () => {
  test("a day done early in its week is not asked for again", () => {
    // Day 2 (Tuesday) was logged on Monday, so on Tuesday the next is day 3.
    const sessions = [{ local_date: "2026-12-14", day_key: "day-2" }];
    expect(nextUndone(sundayStart, sessions, "2026-12-15")).toMatchObject({ date: "2026-12-17", dayKey: "day-3" });
  });

  test("a day done late still counts in its week, and next week's comes up again", () => {
    // Day 1 (Sunday) was logged on Wednesday; the next week's day 1 is still planned.
    const sessions = [{ local_date: "2026-12-16", day_key: "day-1" }];
    expect(nextUndone(sundayStart, sessions, "2026-12-18")).toMatchObject({ date: "2026-12-20", dayKey: "day-1" });
  });

  test("with nothing logged, today's day is next", () => {
    expect(nextUndone(sundayStart, [], "2026-12-13")).toMatchObject({ date: "2026-12-13", dayKey: "day-1" });
  });
});
