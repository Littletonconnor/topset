// "week3": an intermediate lifter in week 3 of a 12-week upper/lower program
// that started Monday 30 Nov 2026. Weeks 1 and 2 are logged in full and week
// 3 has its Monday session, so "today" is Tuesday 15 Dec 2026. A demo lifter
// passes its own start and how many full weeks to log before that Monday.
import { ProgramID, VersionID } from "@topset/schema/ids.ts";
import { ProgramDay } from "@topset/schema/program.ts";
import type { AthleteID } from "@topset/schema/ids.ts";
import type { Rpe } from "@topset/schema/primitives.ts";
import { programs, programVersions } from "../../src/db/programs.ts";
import { userCaller } from "../../src/services/caller.ts";
import type { Deps } from "../../src/services/caller.ts";
import { saveSession } from "../../src/services/logSession.ts";
import { completedSession, idMaker, insertAthlete, SEED_ACTOR } from "./build.ts";
import type { Lift } from "./build.ts";
import { insertSettingsAndGym, insertWearableData } from "./setup.ts";

const START = "2026-11-30";
/** The scenario's today: Tuesday of week 3. */
export const WEEK3_TODAY = "2026-12-15";

/** Day key, name, offset from Monday, and each lift's week-1 load and weekly step. */
const DAYS = [
  {
    key: "upper-a",
    name: "Upper A",
    offset: 0,
    lifts: [
      ["barbell-bench-press", 205, 5],
      ["barbell-row", 165, 5],
    ],
  },
  {
    key: "lower-a",
    name: "Lower A",
    offset: 1,
    lifts: [
      ["back-squat", 255, 10],
      ["romanian-deadlift", 205, 10],
    ],
  },
  {
    key: "upper-b",
    name: "Upper B",
    offset: 3,
    lifts: [
      ["overhead-press", 115, 5],
      ["pull-up", 0, 0],
    ],
  },
  {
    key: "lower-b",
    name: "Lower B",
    offset: 4,
    lifts: [
      ["deadlift", 315, 10],
      ["leg-press", 360, 20],
    ],
  },
] as const;

const RPES: readonly Rpe[] = [7, 8, 9];

/** Where the program starts (a Monday) and how many full weeks come before the last Monday's session. */
export interface Week3Timing {
  readonly start: string;
  readonly fullWeeks: number;
}

const WEEK3_TIMING: Week3Timing = { start: START, fullWeeks: 2 };

function dateAfter(start: string, days: number): string {
  return new Date(Date.parse(`${start}T00:00:00Z`) + days * 86_400_000).toISOString().slice(0, 10);
}

function programDays() {
  return DAYS.map((day) =>
    ProgramDay.parse({
      day_key: day.key,
      name: day.name,
      weekday: (["mon", "tue", "wed", "thu", "fri"] as const)[day.offset],
      prescriptions: day.lifts.map(([exercise, load], index) => ({
        slot_key: `${day.key}.${index + 1}`,
        exercise_id: exercise,
        sets: 3,
        reps: { min: 6, max: 8 },
        target: load === 0 ? { kind: "bodyweight", added_lb: null } : { kind: "load", load_lb: load },
        rpe: { min: 7, max: 8 },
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
      name: "Upper/Lower Strength",
      goal: "strength",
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
      weeks: 12,
      progression: { kind: "double", miss_limit: 2, miss_action: "hold" },
      effectiveFromWeek: 1,
      days: programDays(),
    });
  });
}

/** Week n's sets for one lift: three working sets, 8, 8 and 7 reps, a step heavier each week. */
function liftFor(lift: (typeof DAYS)[number]["lifts"][number], week: number): Lift {
  const [exercise, load, step] = lift;
  const weekLoad = load + step * (week - 1);
  return [exercise, RPES.map((rpe, i) => [weekLoad, i === 2 ? 7 : 8, rpe] as const)];
}

export async function seedWeek3(
  deps: Deps,
  athlete: { id: AthleteID; name: string },
  timing: Week3Timing = WEEK3_TIMING,
): Promise<void> {
  const { start, fullWeeks } = timing;
  const id = idMaker();
  const program = { id: id("prg", ProgramID), version: id("ver", VersionID) };
  await insertAthlete(deps, athlete);
  await insertProgram(deps, athlete.id, { ...program, start });
  await insertSettingsAndGym(deps, athlete.id, id);
  await insertWearableData(deps, { id: athlete.id, today: dateAfter(start, fullWeeks * 7 + 1) }, id);
  const weeks = Array.from({ length: fullWeeks }, (_, i) => i + 1);
  const logged = [
    ...weeks.flatMap((week) => DAYS.map((day) => ({ week, day }))),
    { week: fullWeeks + 1, day: DAYS[0] },
  ];
  const sessions = logged.map(({ week, day }) =>
    completedSession(
      {
        athlete: athlete.id,
        program,
        name: day.name,
        dayKey: day.key,
        week,
        date: dateAfter(start, (week - 1) * 7 + day.offset),
        lifts: day.lifts.map((lift) => liftFor(lift, week)),
      },
      id,
    ),
  );
  const caller = userCaller(athlete.id);
  await Promise.all(sessions.map(async (session) => saveSession(deps, caller, session)));
}
