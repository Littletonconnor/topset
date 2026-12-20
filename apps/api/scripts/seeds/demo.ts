// The demo lifters Connor signs in as to see the app in different states: a
// first week, a stalled block in kilograms, and a year of training. Each one's
// dates are placed relative to the day it is seeded, so its last workout is
// always within the past week, however long ago the seed ran. A fourth
// account, review@, is the stalled block, for Claude's and ChatGPT's directory
// reviewers: a running program gives every tool something to work on.
import type { AthleteID } from "@topset/schema/ids.ts";
import { simulate } from "@topset/training/test/simulation.ts";
import type { Year } from "@topset/training/test/simYear.ts";
import { addDays, daysBetween } from "@topset/training/weeks.ts";
import { eq } from "drizzle-orm";
import { athletes } from "../../src/db/athletes.ts";
import { userCaller } from "../../src/services/caller.ts";
import type { Deps } from "../../src/services/caller.ts";
import { deleteAccount } from "../../src/services/deleteAccount.ts";
import { saveSession } from "../../src/services/logSession.ts";
import { REVIEW_EMAIL } from "../../src/services/reviewEmail.ts";
import { idMaker, insertAthlete } from "./build.ts";
import { insertSettingsAndGym, insertWearableData } from "./setup.ts";
import { sessionOf, workouts } from "./simulated.ts";
import { seedStalled } from "./stalled.ts";
import { seedWeek3 } from "./week3.ts";

/** The simulation's seed, the one its own test suite runs, so the year is the same every time. */
const SIM_SEED = 20_261_215;

export type DemoSeed = (deps: Deps, athlete: { id: AthleteID; name: string }, today: string) => Promise<void>;

export interface DemoLifter {
  readonly email: string;
  readonly name: string;
  /** What the account shows, for the workflow's summary. */
  readonly about: string;
  readonly seed: DemoSeed;
  /** Signs in with REVIEW_PASSWORD, not an emailed code: the directory reviewers' account. */
  readonly password?: true;
}

/** The latest Monday before `today` (a week back when today is a Monday). */
export function lastMonday(today: string): string {
  const weekday = new Date(`${today}T00:00:00Z`).getUTCDay();
  return addDays(today, -((weekday + 6) % 7 || 7));
}

/** How many days the year has a workout on. */
const workoutDays = (year: Year): number => new Set(year.logs.map((log) => log.date)).size;

/** A simulated year in pounds, broken up by life events, with the most workouts of those. */
export function demoYear(): Year {
  const years = simulate(8, SIM_SEED).years.filter((y) => y.persona.unit === "lb" && y.persona.events.length > 0);
  const [year] = years.toSorted((a, b) => workoutDays(b) - workoutDays(a));
  if (year === undefined) {
    throw new Error("The simulation has no pound lifter whose year is interrupted");
  }
  return year;
}

/** The year moved by whole weeks so its last workout falls before `today`, weekdays unchanged. */
export function shiftedYear(year: Year, today: string): Year {
  const last =
    year.logs
      .map((log) => log.date)
      .toSorted()
      .at(-1) ?? today;
  const offset = Math.floor(daysBetween(last, addDays(today, -1)) / 7) * 7;
  return { ...year, logs: year.logs.map((log) => ({ ...log, date: addDays(log.date, offset) })) };
}

const firstWeek: DemoSeed = async (deps, athlete, today) =>
  seedWeek3(deps, athlete, { start: lastMonday(today), fullWeeks: 0 });

const stalled: DemoSeed = async (deps, athlete, today) => seedStalled(deps, athlete, addDays(lastMonday(today), -42));

const aYear: DemoSeed = async (deps, athlete, today) => {
  const year = shiftedYear(demoYear(), today);
  const id = idMaker();
  await insertAthlete(deps, athlete);
  await deps.db
    .update(athletes)
    .set({ experience: year.persona.experience, bodyweightLb: year.persona.bodyweight_lb, goalNote: null })
    .where(eq(athletes.id, athlete.id));
  await insertSettingsAndGym(deps, athlete.id, id);
  await insertWearableData(deps, { id: athlete.id, today }, id);
  const caller = userCaller(athlete.id);
  // One at a time: a year is a few hundred workouts, and the pool is small.
  await workouts(year).reduce<Promise<unknown>>(
    async (previous, logs) => previous.then(async () => saveSession(deps, caller, sessionOf(athlete.id, logs, id))),
    Promise.resolve(),
  );
};

export const DEMO_LIFTERS: readonly DemoLifter[] = [
  {
    email: "demo-new@gettopset.app",
    name: "Riley",
    about: "First week: an upper/lower program started on Monday, one workout logged",
    seed: firstWeek,
  },
  {
    email: "demo-stalled@gettopset.app",
    name: "Alex",
    about: "Week 7 in kilograms: bench stalled three sessions, sore knee, a missed week",
    seed: stalled,
  },
  {
    email: "demo-year@gettopset.app",
    name: "Jordan",
    about: "A year of training in pounds: about 140 workouts, travel and a layoff",
    seed: aYear,
  },
  {
    email: REVIEW_EMAIL,
    name: "Sam",
    about:
      "Week 7 in kilograms with a stalled bench, for Claude's and ChatGPT's directory reviewers; signs in with a password",
    seed: stalled,
    password: true,
  },
];

/** Deletes everything the athlete has, then seeds the lifter as of `today`. Safe to run again. */
export async function reseedDemoLifter(
  deps: Deps,
  lifter: DemoLifter,
  at: { athleteId: AthleteID; today: string },
): Promise<void> {
  await deleteAccount(deps, userCaller(at.athleteId));
  await lifter.seed(deps, { id: at.athleteId, name: lifter.name }, at.today);
}
