// "stalled": a lifter in week 7 of a 10-week hypertrophy block who logs in
// kilograms, with a sore knee. The bench has stalled for three sessions, the
// overhead press holds its load while RPE climbs, the squat still moves, and
// week 5 lost two sessions to travel. "Today" is Tuesday 15 Dec 2026, as in
// week3, so coaching evals can ask about stalls, deloads, drift and gaps. A
// demo lifter passes its own start, a Monday six weeks before its last one.
import { ProgramID, VersionID } from "@topset/schema/ids.ts";
import { ProgramDay } from "@topset/schema/program.ts";
import type { AthleteID } from "@topset/schema/ids.ts";
import type { Rpe } from "@topset/schema/primitives.ts";
import { toPounds } from "@topset/training/units.ts";
import { eq } from "drizzle-orm";
import { athletes } from "../../src/db/athletes.ts";
import { programs, programVersions } from "../../src/db/programs.ts";
import { gyms, settings } from "../../src/db/settings.ts";
import { userCaller } from "../../src/services/caller.ts";
import type { Deps } from "../../src/services/caller.ts";
import { saveSession } from "../../src/services/logSession.ts";
import { completedSession, idMaker, insertAthlete, SEED_ACTOR } from "./build.ts";
import type { Lift } from "./build.ts";
import { insertSettingsAndGym, insertWearableData } from "./setup.ts";

const START = "2026-11-02";
const WEEKS_LOGGED = 6;
/** Week 5's Upper B and Lower B were missed: the lifter was travelling. */
const MISSED = new Set(["5:upper-b", "5:lower-b"]);

type Sets = Lift[1];
type Line = (week: number) => Sets;

/** Pounds for a load the lifter chose in kilograms, as the app stores it. */
const kg = (value: number): number => toPounds(value, "kg");

const three = (loadKg: number, reps: readonly number[], rpes: readonly Rpe[]): Sets =>
  reps.map((rep, i) => [kg(loadKg), rep, rpes[i] ?? 8] as const);

/** Up 2.5 kg a week for three weeks, then stuck at 97.5 with reps sliding. */
const bench: Line = (week) =>
  week <= 3
    ? three(92.5 + 2.5 * (week - 1), [8, 8, 7], [7, 8, 9])
    : three(97.5, week === 4 ? [7, 6, 6] : [6, 6, 5], [9, 9, 10]);
/** The same 52.5 every week, with RPE creeping up a point every two weeks. */
const PRESS_RPE: readonly Rpe[] = [7, 7, 8, 8, 9, 9];
const press: Line = (week) => {
  const rpe = PRESS_RPE[week - 1] ?? 9;
  return three(52.5, [8, 8, 8], [rpe, rpe, rpe]);
};
const steady =
  (load: number, step: number, reps: readonly number[] = [10, 10, 9]): Line =>
  (week) =>
    three(load + step * (week - 1), reps, [7, 8, 8]);

const DAYS = [
  {
    key: "upper-a",
    name: "Upper A",
    offset: 0,
    lifts: [
      ["barbell-bench-press", bench, 92.5],
      ["chest-supported-dumbbell-row", steady(27.5, 2.5), 27.5],
    ],
  },
  {
    key: "lower-a",
    name: "Lower A",
    offset: 1,
    lifts: [
      ["back-squat", steady(102.5, 5, [8, 8, 7]), 102.5],
      ["seated-leg-curl", steady(40, 2.5, [12, 12, 11]), 40],
    ],
  },
  {
    key: "upper-b",
    name: "Upper B",
    offset: 3,
    lifts: [
      ["overhead-press", press, 52.5],
      ["lat-pulldown", steady(62.5, 2.5), 62.5],
    ],
  },
  {
    key: "lower-b",
    name: "Lower B",
    offset: 4,
    lifts: [
      ["romanian-deadlift", steady(85, 5, [8, 8, 8]), 85],
      ["leg-press", steady(122.5, 10, [12, 12, 10]), 122.5],
    ],
  },
] as const;

function dateAfter(start: string, days: number): string {
  return new Date(Date.parse(`${start}T00:00:00Z`) + days * 86_400_000).toISOString().slice(0, 10);
}

function programDays() {
  return DAYS.map((day) =>
    ProgramDay.parse({
      day_key: day.key,
      name: day.name,
      weekday: (["mon", "tue", "wed", "thu", "fri"] as const)[day.offset],
      prescriptions: day.lifts.map(([exercise, , load], index) => ({
        slot_key: `${day.key}.${index + 1}`,
        exercise_id: exercise,
        sets: 3,
        reps: index === 0 ? { min: 6, max: 8 } : { min: 8, max: 12 },
        target: { kind: "load", load_lb: kg(load) },
        rpe: { min: 7, max: 9 },
      })),
    }),
  );
}

async function insertProgram(
  deps: Deps,
  athlete: AthleteID,
  ids: { id: ProgramID; version: VersionID; start: string },
) {
  const meta = { athleteId: athlete, createdBy: SEED_ACTOR, updatedBy: SEED_ACTOR };
  await deps.db.transaction(async (tx) => {
    await tx.insert(programs).values({
      id: ids.id,
      ...meta,
      name: "Upper/Lower Hypertrophy",
      goal: "muscle",
      status: "active",
      currentVersionId: ids.version,
      startedOn: ids.start,
      origin: "built",
    });
    await tx.insert(programVersions).values({
      id: ids.version,
      ...meta,
      programId: ids.id,
      number: 1,
      weeks: 10,
      progression: { kind: "double", miss_limit: 2, miss_action: "hold" },
      effectiveFromWeek: 1,
      days: programDays(),
    });
  });
}

/** The lifter's own facts: building muscle, kilograms, and a knee to work around. */
async function personalize(deps: Deps, athlete: AthleteID): Promise<void> {
  await deps.db
    .update(athletes)
    .set({
      goal: "muscle",
      goalNote: "Bigger chest and shoulders",
      constraints: [{ area: "left knee", note: "Aches below parallel on squats", since: "2026-11-20" }],
    })
    .where(eq(athletes.id, athlete));
  await deps.db.update(settings).set({ units: "kg" }).where(eq(settings.athleteId, athlete));
  await deps.db
    .update(gyms)
    .set({
      barLb: kg(20),
      platesLb: [25, 20, 15, 10, 5, 2.5, 1.25].map(kg),
      dumbbells: { min_lb: kg(2.5), max_lb: kg(50), step_lb: kg(2.5) },
      machineStepLb: kg(2.5),
    })
    .where(eq(gyms.athleteId, athlete));
}

export async function seedStalled(
  deps: Deps,
  athlete: { id: AthleteID; name: string },
  start: string = START,
): Promise<void> {
  const id = idMaker();
  const program = { id: id("prg", ProgramID), version: id("ver", VersionID) };
  await insertAthlete(deps, athlete);
  await insertProgram(deps, athlete.id, { ...program, start });
  await insertSettingsAndGym(deps, athlete.id, id);
  await personalize(deps, athlete.id);
  await insertWearableData(deps, { id: athlete.id, today: dateAfter(start, WEEKS_LOGGED * 7 + 1) }, id);
  const weeks = Array.from({ length: WEEKS_LOGGED }, (_, i) => i + 1);
  const logged = [...weeks.flatMap((week) => DAYS.map((day) => ({ week, day }))), { week: 7, day: DAYS[0] }].filter(
    ({ week, day }) => !MISSED.has(`${week}:${day.key}`),
  );
  const sessions = logged.map(({ week, day }) =>
    completedSession(
      {
        athlete: athlete.id,
        program,
        name: day.name,
        dayKey: day.key,
        week,
        date: dateAfter(start, (week - 1) * 7 + day.offset),
        lifts: day.lifts.map(([exercise, line]) => [exercise, line(week)] as const),
      },
      id,
    ),
  );
  const caller = userCaller(athlete.id);
  await Promise.all(sessions.map(async (session) => saveSession(deps, caller, session)));
}
