import { Prescription, ProgramDay } from "@topset/schema/program.ts";
import { describe, expect, test } from "vitest";
import { plannedDays } from "./plan.ts";
import { changeLines, weeksLine } from "./programDisplay.ts";
import { settleSets } from "./programSets.ts";
import { settleWeeks, slotInWeek, writtenSlot } from "./programWeeks.ts";

const squat = Prescription.parse({
  slot_key: "squat.1",
  exercise_id: "back-squat",
  sets: 4,
  reps: { min: 6, max: 6 },
  target: { kind: "pct_e1rm", pct: 70, max_lb: 315 },
  by_week: [
    { week: 2, reps: { min: 5, max: 5 }, pct: 75 },
    { week: 3, sets: 5, amrap_last: true, pct: 80 },
  ],
});

describe("a lift in one week", () => {
  test("a listed week runs its own numbers of the same max; any other runs as written", () => {
    expect(writtenSlot(squat, 3)).toMatchObject({
      sets: 5,
      reps: { min: 6, max: 6 },
      amrap_last: true,
      target: { pct: 80, max_lb: 315 },
    });
    expect(writtenSlot(squat, 1)).toEqual(squat);
    expect(writtenSlot(squat, null)).toEqual(squat);
  });

  test("the ramp leaves it alone and moves the others", () => {
    const ramped = new Map([["squat.1", { sets: 9, rpe: null }]]);
    expect(slotInWeek(squat, { week: 1, ramped }).sets).toBe(4);
    expect(slotInWeek({ ...squat, by_week: null }, { week: 1, ramped }).sets).toBe(9);
  });

  test("planned sets count the week's own", () => {
    const day = ProgramDay.parse({ day_key: "squat", name: "Squat", weekday: "mon", prescriptions: [squat] });
    const block = { start: "2026-11-02", weeks: 4, deload_weeks: [] };
    const planned = plannedDays(
      { version: { days: [day], weeks: 4, deload: null }, block },
      { from: "2026-11-02", to: "2026-11-29" },
    );
    expect(planned.map((session) => session.sets)).toEqual([4, 4, 5, 4]);
  });
});

describe("an edit to a lift whose weeks are written out", () => {
  test("holds in every week, and the rest of each week stays", () => {
    expect(settleWeeks(squat, { ...squat, sets: 3 }).by_week).toEqual([
      { week: 2, reps: { min: 5, max: 5 }, pct: 75 },
      { week: 3, amrap_last: true, pct: 80 },
    ]);
  });

  test("a target without a percent drops the percents, and a week left with nothing goes", () => {
    const next = { ...squat, reps: { min: 8, max: 10 }, target: { kind: "rpe" as const } };
    expect(settleWeeks(squat, next).by_week).toEqual([{ week: 3, sets: 5, amrap_last: true }]);
    expect(settleWeeks(squat, { ...next, sets: 3, amrap_last: true }).by_week).toBeNull();
  });

  test("a change to the weeks alone shows in the diff", () => {
    const lines = changeLines(squat, { ...squat, by_week: null });
    expect(lines.from).toContain("week 3: 5 sets, last set as many as possible, 80%");
    expect(lines.to).toContain("same every week");
    expect(weeksLine(null)).toBe("same every week");
  });
});

const five = { min: 5, max: 5 };
const three = { min: 3, max: 3 };
const setBySet = Prescription.parse({
  slot_key: "squat.1",
  exercise_id: "back-squat",
  sets: 3,
  reps: five,
  amrap_last: true,
  target: { kind: "pct_e1rm", pct: 85, max_lb: 315 },
  by_set: [65, 75, 85].map((pct) => ({ reps: five, pct })),
  by_week: [
    { week: 2, by_set: [70, 80, 90].map((pct) => ({ reps: three, pct })) },
    { week: 3, sets: 5, pct: 60 },
  ],
});

describe("a lift with a weight for each set", () => {
  test("a week's own sets run, led by the heaviest; a week with one number does every set the same", () => {
    expect(writtenSlot(setBySet, 2)).toMatchObject({ sets: 3, reps: three, target: { pct: 90, max_lb: 315 } });
    expect(writtenSlot(setBySet, 3)).toMatchObject({ by_set: null, sets: 5, reps: five, target: { pct: 60 } });
    expect(writtenSlot(setBySet, 4)).toEqual(setBySet);
  });

  test("a new count makes every set the same, in every week", () => {
    const next = settleSets(setBySet, { ...setBySet, sets: 4 });
    expect(next.by_set).toBeNull();
    expect(settleWeeks(setBySet, next).by_week).toBeNull();
  });

  test("a new max or rest keeps the sets", () => {
    const next = { ...setBySet, rest_s: 240, target: { kind: "pct_e1rm" as const, pct: 85, max_lb: 330 } };
    expect(settleSets(setBySet, next)).toEqual(next);
    expect(settleWeeks(setBySet, next).by_week).toEqual(setBySet.by_week);
  });

  test("new sets lead the lift by their heaviest", () => {
    const by_set = [90, 70].map((pct) => ({ reps: three, pct }));
    expect(settleSets(setBySet, { ...setBySet, by_set })).toMatchObject({ sets: 2, reps: three, target: { pct: 90 } });
  });
});
