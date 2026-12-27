import { expect, it } from "vitest";
import { periodBefore, periodOn, periodsIn, startsOn } from "../src/services/automaticPeriods.ts";

it("gives a week to the month its Monday is in", () => {
  expect(periodsIn("miles", "2026-12-01").map((week) => week.from)).toEqual([
    "2026-12-07",
    "2026-12-14",
    "2026-12-21",
    "2026-12-28",
  ]);
  expect(periodsIn("miles", "2027-02-01").map((week) => week.from)[0]).toBe("2027-02-01");
});

it("runs a monthly one from the 1st to the last day", () => {
  const february = periodOn("new_bests", "2027-02-14");
  expect(february).toEqual({ from: "2027-02-01", to: "2027-02-28" });
  expect(periodBefore("new_bests", february)).toEqual({ from: "2027-01-01", to: "2027-01-31" });
});

it("starts a week today on a Monday and on the next one any other day", () => {
  expect(startsOn("plan", "2026-12-14")).toBe("2026-12-14");
  expect(startsOn("plan", "2026-12-15")).toBe("2026-12-21");
  expect(startsOn("fastest_mile", "2026-12-15")).toBe("2026-12-01");
});
