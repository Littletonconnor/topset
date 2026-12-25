// A program stopped in week 3 and picked up again weeks later plans week 3
// from the day it resumed, plans nothing while it was stopped, and its next
// session is the first one of the resumed week that isn't done.
import { ProgramDay } from "@topset/schema/program.ts";
import { describe, expect, it } from "vitest";
import { nextUndone, plannedDays } from "../src/services/plan.ts";
import type { PlanScope } from "../src/services/plan.ts";

const day = (key: string, weekday: "mon" | "wed" | "fri") =>
  ProgramDay.parse({
    day_key: key,
    name: key,
    weekday,
    prescriptions: [
      { slot_key: `${key}.1`, exercise_id: "back-squat", sets: 3, reps: { min: 5, max: 5 }, target: { kind: "rpe" } },
    ],
  });

// Started Monday 2 November; stopped Wednesday 18 November in week 3; picked week 3 up again Thursday 10 December.
const scope: PlanScope = {
  version: { days: [day("push", "mon"), day("pull", "wed"), day("legs", "fri")], weeks: 8, deload: null },
  block: {
    start: "2026-11-02",
    weeks: 8,
    deload_weeks: [],
    resumes: [{ stopped_on: "2026-11-18", resumed_on: "2026-12-10", week: 3 }],
  },
};

describe("a resumed program's plan", () => {
  it("plans nothing while it was stopped and week 3 again from the day it resumed", () => {
    const planned = plannedDays(scope, { from: "2026-11-16", to: "2026-12-16" });
    expect(planned.map((p) => [p.date, p.dayKey, p.week])).toEqual([
      ["2026-11-16", "push", 3],
      ["2026-11-18", "pull", 3],
      ["2026-12-11", "legs", 3],
      ["2026-12-14", "push", 3],
      ["2026-12-16", "pull", 3],
    ]);
  });

  it("starts the resumed week from its first undone day, not the days done before the stop", () => {
    const sessions = [
      { local_date: "2026-11-16", day_key: "push" },
      { local_date: "2026-12-11", day_key: "legs" },
    ];
    expect(nextUndone(scope, sessions, "2026-12-12")).toMatchObject({ date: "2026-12-14", dayKey: "push", week: 3 });
  });
});

describe("an easy week after a long break", () => {
  // Week 3 was the one to go on from, so the easy week runs in week 2's place.
  const easy: PlanScope = {
    ...scope,
    block: {
      ...scope.block,
      resumes: [{ stopped_on: "2026-11-18", resumed_on: "2026-12-28", week: 2, easy: true }],
    },
  };

  it("plans two sets of each lift, then all of them from the week the program goes on with", () => {
    const planned = plannedDays(easy, { from: "2026-12-28", to: "2027-01-06" });
    expect(planned.map((p) => [p.date, p.week, p.sets])).toEqual([
      ["2026-12-28", 2, 2],
      ["2026-12-30", 2, 2],
      ["2027-01-01", 2, 2],
      ["2027-01-04", 3, 3],
      ["2027-01-06", 3, 3],
    ]);
  });
});
