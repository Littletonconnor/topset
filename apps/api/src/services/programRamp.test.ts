import { describe, expect, test } from "vitest";
import { ProgramDay } from "@topset/schema/program.ts";
import type { LoggedSession } from "./history.ts";
import { rampedSlot, rampedWeek } from "./programRamp.ts";

const push = ProgramDay.parse({
  day_key: "push",
  name: "Push",
  weekday: "mon",
  prescriptions: [
    {
      slot_key: "push.1",
      exercise_id: "barbell-bench-press",
      sets: 3,
      reps: { min: 8, max: 10 },
      rpe: { min: 7, max: 8 },
      target: { kind: "rpe" },
    },
    {
      slot_key: "push.2",
      exercise_id: "cable-fly",
      sets: 3,
      reps: { min: 10, max: 15 },
      rpe: { min: 8, max: 9 },
      target: { kind: "rpe" },
    },
  ],
});

const sets = (reps: number[], rpe: number) =>
  reps.map((r) => ({ type: "working" as const, load_lb: 100, reps: r, rpe }));

function session(date: string, bench: number[], fly: number[]): LoggedSession {
  return {
    id: `ses_${date}`,
    local_date: date,
    status: "completed",
    bodyweight_lb: null,
    day_key: "push",
    exercises: [
      { exercise_id: "barbell-bench-press", slot_key: "push.1", sets: sets(bench, 8) },
      { exercise_id: "cable-fly", slot_key: "push.2", sets: sets(fly, 9) },
    ],
  };
}

const block = { start: "2026-11-02", weeks: 5, deload_weeks: [] };
const sessions = [session("2026-11-02", [8, 8, 8], [12, 12, 11]), session("2026-11-09", [8, 8, 7], [12, 12, 12])];
const version = { days: [push], weeks: 5, deload: null, ramp: true };

describe("a ramping program's week", () => {
  test("week 3: chest met its targets in week 1, so bench gains a set, and RPE climbs", () => {
    const ramped = rampedWeek({ version, block, sessions, week: 3 });
    expect(Object.fromEntries(ramped ?? [])).toEqual({
      "push.1": { sets: 4, rpe: { min: 8, max: 9 } },
      "push.2": { sets: 3, rpe: { min: 9, max: 10 } },
    });
    const [bench] = push.prescriptions;
    expect(bench === undefined ? null : rampedSlot(bench, ramped)).toMatchObject({ sets: 4, rpe: { min: 8, max: 9 } });
  });

  test("a percent names the heaviest week; the week runs at its own percent and reps, of the same max", () => {
    const squat = ProgramDay.parse({
      ...push,
      prescriptions: [
        {
          slot_key: "push.1",
          exercise_id: "back-squat",
          sets: 3,
          reps: { min: 3, max: 3 },
          amrap_last: true,
          target: { kind: "pct_e1rm", pct: 85, max_lb: 315 },
        },
      ],
    });
    const deload = { weeks: [4], sets_delta: -1, load_pct: -10 };
    const week = (at: number) => {
      const ramped = rampedWeek({
        version: { days: [squat], weeks: 4, deload, ramp: true },
        block: { start: "2026-11-02", weeks: 4, deload_weeks: [4] },
        sessions: [],
        week: at,
      });
      return squat.prescriptions.map((slot) => rampedSlot(slot, ramped)).at(0);
    };
    expect(week(1)).toMatchObject({
      reps: { min: 5, max: 5 },
      amrap_last: false,
      target: { kind: "pct_e1rm", pct: 75, max_lb: 315 },
    });
    expect(week(3)).toMatchObject({ reps: { min: 3, max: 3 }, amrap_last: true, target: { pct: 85 } });
    expect(week(4)).toMatchObject({ target: { pct: 65, max_lb: 315 } });
  });

  test("a program that doesn't ramp runs as written", () => {
    expect(rampedWeek({ version: { ...version, ramp: false }, block, sessions, week: 3 })).toBeNull();
  });
});
