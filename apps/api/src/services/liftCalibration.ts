// How sure Topset is of each lift's strength, from the logged sets: the same
// calibration the app runs before a workout, so an AI reads the state the
// lifter's phone acts on. Nothing is stored; it is rebuilt on every read.
import { and, eq, gte, isNull, lte, ne } from "drizzle-orm";
import type { Athlete } from "@topset/schema/athlete.ts";
import { calibrateMany } from "@topset/training/calibration/firstLoad.ts";
import { LIFT_RATIOS } from "@topset/training/calibration/priors.ts";
import type { Calibration } from "@topset/training/calibration/types.ts";
import { formatLb } from "@topset/training/display.ts";
import type { Exposure as MathExposure } from "@topset/training/progression/types.ts";
import { sessionExercises, sessions as sessionRows, sets } from "../db/sessions.ts";
import type { Caller, Deps } from "./caller.ts";
import { exerciseById } from "./catalog.ts";
import { plural } from "./display.ts";
import type { LoggedSession } from "./history.ts";

/** Calibration stops learning the lifter's rating bias after this many near-failure sessions. */
const NEAR_FAILURE_CAP = 6;

/** The lift and every lift its first guess can come from, nearest first. */
export function calibrationChain(id: string): string[] {
  const chain = [id];
  for (let from = LIFT_RATIOS[id]?.from; from !== undefined && !chain.includes(from);) {
    chain.push(from);
    from = LIFT_RATIOS[from]?.from;
  }
  return chain;
}

/** Sessions with a working set at RPE 9 or 10, up to the cap. */
export function nearFailureSessions(sessions: readonly LoggedSession[]): number {
  const hard = sessions.filter((session) =>
    session.exercises.some((entry) => entry.sets.some((set) => set.type !== "warmup" && (set.rpe ?? 0) >= 9)),
  );
  return Math.min(hard.length, NEAR_FAILURE_CAP);
}

/** nearFailureSessions without loading every set: one query that stops at the cap. */
export async function countNearFailure(deps: Deps, caller: Caller, to: string): Promise<number> {
  const rows = await deps.db
    .selectDistinct({ id: sessionRows.id })
    .from(sets)
    .innerJoin(
      sessionExercises,
      and(eq(sessionExercises.athleteId, sets.athleteId), eq(sessionExercises.id, sets.sessionExerciseId)),
    )
    .innerJoin(
      sessionRows,
      and(eq(sessionRows.athleteId, sets.athleteId), eq(sessionRows.id, sessionExercises.sessionId)),
    )
    .where(
      and(
        eq(sets.athleteId, caller.athleteId),
        eq(sessionRows.status, "completed"),
        isNull(sessionRows.deletedAt),
        isNull(sessionExercises.deletedAt),
        isNull(sets.deletedAt),
        lte(sessionRows.localDate, to),
        ne(sets.type, "warmup"),
        gte(sets.rpe, 9),
      ),
    )
    .limit(NEAR_FAILURE_CAP);
  return rows.length;
}

/** Each exercise's sessions, most recent first, as calibration reads them. */
function historiesOf(sessions: readonly LoggedSession[]): Record<string, MathExposure[]> {
  const histories: Record<string, MathExposure[]> = {};
  for (const session of sessions.toReversed()) {
    for (const entry of session.exercises) {
      (histories[entry.exercise_id] ??= []).push({ local_date: session.local_date, sets: entry.sets });
    }
  }
  return histories;
}

export interface CalibrationScope {
  readonly athlete: Pick<Athlete, "experience" | "sex" | "bodyweight_lb">;
  /** Completed sessions, oldest first, holding at least each lift's chain. */
  readonly sessions: readonly LoggedSession[];
  /** Near-failure sessions on any lift. */
  readonly nearFailure: number;
  readonly asOf: string;
}

/** Calibrations for catalog lifts; a lift outside the catalog has none. */
export function liftCalibrations(ids: readonly string[], scope: CalibrationScope): Map<string, Calibration> {
  const { athlete } = scope;
  return calibrateMany(ids, {
    lifter: {
      experience: athlete.experience,
      sex: athlete.sex,
      bodyweight_lb: athlete.bodyweight_lb,
      near_failure_sessions: scope.nearFailure,
    },
    as_of: scope.asOf,
    histories: historiesOf(scope.sessions),
    exercise: (id) => exerciseById(id),
  });
}

function sourceWords(calibration: Calibration): string {
  switch (calibration.source) {
    case "history": {
      return `from ${plural(calibration.sessions, "workout")}`;
    }
    case "related": {
      const from = calibration.from_exercise_id;
      return `guessed from ${from === null ? "a related lift" : (exerciseById(from)?.name ?? from)}`;
    }
    case "bodyweight": {
      return "guessed from bodyweight and experience";
    }
    case "floor": {
      return "nothing to go on yet, so a safe starting floor";
    }
  }
}

const STATE_WORDS = {
  finding: "Still finding its weight",
  settling: "Settling",
  calibrated: "Calibrated",
} as const;

const STATE_NEXT = {
  finding: "Starts light; the first working set moves the rest.",
  settling: "Loads still move with each rated set.",
  calibrated: "Loads follow the progression rule.",
} as const;

/** "Settling: est. max about 230 (215–245), from 2 workouts. Loads still move with each rated set." */
export function calibrationDisplay(calibration: Calibration): string {
  const { e1rm_lb: e1rm, spread } = calibration;
  const range = `${formatLb(e1rm * (1 - spread), true)}–${formatLb(e1rm * (1 + spread), true)}`;
  return (
    `${STATE_WORDS[calibration.state]}: est. max about ${formatLb(e1rm, true)} (${range}), ` +
    `${sourceWords(calibration)}. ${STATE_NEXT[calibration.state]}`
  );
}
