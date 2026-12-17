// The demo lifters Connor signs in as: each one seeds as of the day it runs,
// with its last workout in the past week and nothing in the future, and
// seeding again replaces the data rather than adding to it.
import { randomUUID } from "node:crypto";
import { addDays } from "@topset/training/weeks.ts";
import { eq } from "drizzle-orm";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { DEMO_LIFTERS, demoYear, lastMonday, reseedDemoLifter, shiftedYear } from "../scripts/seeds/demo.ts";
import { programs } from "../src/db/programs.ts";
import { sessions } from "../src/db/sessions.ts";
import { settings } from "../src/db/settings.ts";
import { athleteIdForUser } from "../src/services/auth.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";

/** A Thursday. */
const TODAY = "2026-12-17";

let database: TestDatabase;

const weekday = (date: string): number => new Date(`${date}T00:00:00Z`).getUTCDay();

/** Seeds one demo lifter as of TODAY, and reads back their workouts, programs and settings. */
async function seeded(email: string) {
  const lifter = DEMO_LIFTERS.find((l) => l.email === email);
  if (lifter === undefined) {
    throw new Error(`No demo lifter ${email}`);
  }
  const athleteId = athleteIdForUser(randomUUID());
  await reseedDemoLifter(database.deps, lifter, { athleteId, today: TODAY });
  const db = database.deps.db;
  return {
    workouts: await db.select().from(sessions).where(eq(sessions.athleteId, athleteId)),
    programs: await db.select().from(programs).where(eq(programs.athleteId, athleteId)),
    settings: await db.select().from(settings).where(eq(settings.athleteId, athleteId)),
  };
}

beforeAll(async () => {
  database = await createTestDatabase();
});

afterAll(async () => database.drop());

describe("lastMonday", () => {
  it("is the Monday before today, a week back on a Monday", () => {
    expect(lastMonday("2026-12-17")).toBe("2026-12-14");
    expect(lastMonday("2026-12-15")).toBe("2026-12-14");
    expect(lastMonday("2026-12-14")).toBe("2026-12-07");
    expect(lastMonday("2026-12-20")).toBe("2026-12-14");
  });
});

describe("shiftedYear", () => {
  it("ends the year before today and keeps every weekday", () => {
    const year = demoYear();
    for (const today of ["2026-12-17", "2027-06-02", "2026-03-01"]) {
      const shifted = shiftedYear(year, today);
      const last =
        shifted.logs
          .map((log) => log.date)
          .toSorted()
          .at(-1) ?? "";
      expect(last < today, today).toBe(true);
      expect(last >= addDays(today, -7), today).toBe(true);
      expect(shifted.logs.map((log) => weekday(log.date))).toEqual(year.logs.map((log) => weekday(log.date)));
    }
  });
});

describe.each(DEMO_LIFTERS.map((lifter) => [lifter.email, lifter] as const))(
  "%s",
  { timeout: 120_000 },
  (_email, lifter) => {
    const athleteId = athleteIdForUser(randomUUID());

    const workoutDates = async () =>
      (await database.deps.db.select().from(sessions).where(eq(sessions.athleteId, athleteId))).map((s) => s.localDate);

    it("seeds a past week's workout and nothing after today, the same each time", async () => {
      await reseedDemoLifter(database.deps, lifter, { athleteId, today: TODAY });
      const first = (await workoutDates()).toSorted();
      await reseedDemoLifter(database.deps, lifter, { athleteId, today: TODAY });
      const again = (await workoutDates()).toSorted();

      expect(again).toEqual(first);
      expect(first.length).toBeGreaterThan(0);
      const last = first.at(-1) ?? "";
      expect(last < TODAY).toBe(true);
      expect(last >= addDays(TODAY, -7)).toBe(true);
    });

    it("moves with the day it is seeded", async () => {
      const later = addDays(TODAY, 30);
      await reseedDemoLifter(database.deps, lifter, { athleteId, today: later });
      const dates = (await workoutDates()).toSorted();
      expect((dates.at(-1) ?? "") < later).toBe(true);
      expect((dates.at(-1) ?? "") >= addDays(later, -7)).toBe(true);
    });
  },
);

describe("what each demo lifter shows", { timeout: 120_000 }, () => {
  it("new: one workout, in a program that started on Monday", async () => {
    const { workouts, programs: own } = await seeded("demo-new@gettopset.app");
    expect(workouts).toHaveLength(1);
    expect(own.map((p) => p.startedOn)).toEqual([lastMonday(TODAY)]);
  });

  it("stalled: week 7 of a block, in kilograms", async () => {
    const { workouts, programs: own, settings: ownSettings } = await seeded("demo-stalled@gettopset.app");
    expect(workouts.length).toBeGreaterThan(20);
    expect(own.map((p) => p.startedOn)).toEqual([addDays(lastMonday(TODAY), -42)]);
    expect(ownSettings.map((s) => s.units)).toEqual(["kg"]);
  });

  it("year: over a hundred workouts across a year", async () => {
    const { workouts } = await seeded("demo-year@gettopset.app");
    expect(workouts.length).toBeGreaterThan(100);
    const dates = workouts.map((w) => w.localDate).toSorted();
    expect(dates[0] ?? "").toMatch(/^2025-12|^2026-01/);
  });
});
