// One simulated workout: each lift of the day, with Topset's calibration of
// it read from everything logged so far, as the app reads it.
import { calibrateMany, calibratedLoad } from "../src/calibration/firstLoad.ts";
import type { Calibration } from "../src/calibration/types.ts";
import { DEFAULT_STEPS } from "../src/types.ts";
import type { GymInput } from "../src/types.ts";
import type { Body, Persona } from "./simLifter.ts";
import { runLift } from "./simLift.ts";
import { KG_STEPS, exercise, isDeloadWeek } from "./simProgram.ts";
import type { SimExercise, Slot } from "./simProgram.ts";
import type { LiftLog, LiftMemory } from "./simSession.ts";
import type { Random } from "./simRandom.ts";
import { isRecording, recordCalibration } from "./simRecord.ts";

/** Near-failure sessions stop counting toward rating practice after this many. */
const NEAR_FAILURE_CAP = 6;

export interface State {
  readonly persona: Persona;
  readonly random: Random;
  readonly body: Body;
  readonly memory: Map<string, LiftMemory>;
  readonly logs: LiftLog[];
  readonly home: GymInput;
  nearFailure: number;
  session: number;
  aiSentOn: string | null;
}

/** One day of the program: its lifts, date, block week and gym. */
export interface Day {
  readonly slots: readonly Slot[];
  readonly date: string;
  readonly week: number;
  readonly gym: GymInput;
}

function memoryOf(state: State, id: string): LiftMemory {
  let found = state.memory.get(id);
  if (found === undefined) {
    found = { history: [], next: null, last_date: null };
    state.memory.set(id, found);
  }
  return found;
}

function lifterOf(state: State) {
  return {
    experience: state.persona.experience,
    sex: state.persona.sex,
    bodyweight_lb: state.persona.bodyweight_lb,
    near_failure_sessions: Math.min(state.nearFailure, NEAR_FAILURE_CAP),
  };
}

function historiesOf(state: State) {
  return Object.fromEntries([...state.memory].map(([key, m]) => [key, m.history]));
}

export function calibrationOf(state: State, id: string, date: string): Calibration | undefined {
  return calibrateMany([id], { lifter: lifterOf(state), as_of: date, histories: historiesOf(state), exercise }).get(id);
}

/** Sessions of a lift while it finds its weight are where the first numbers are set; those are recorded. */
const RECORDED_SESSIONS = 6;

/** The bottom of the reps at the top RPE: the set calibration asks a load for. */
function firstTarget(slot: Slot): { reps: number; rpe: number } {
  return { reps: slot.prescription.reps?.min ?? 8, rpe: slot.prescription.rpe?.max ?? 8 };
}

function recordFirstNumbers(state: State, day: Day & { readonly slot: Slot }, calibration: Calibration): void {
  const { slot } = day;
  const ex = exercise(slot.exercise_id);
  const own = state.memory.get(slot.exercise_id)?.history.length ?? 0;
  if (!isRecording() || ex?.tracking !== "weight_reps" || own > RECORDED_SESSIONS) {
    return;
  }
  const target = firstTarget(slot);
  const load = calibratedLoad(calibration, target, { exercise: ex, gym: day.gym });
  const call = { lifter: lifterOf(state), histories: historiesOf(state), target, gym: day.gym };
  recordCalibration({ lift: slot.exercise_id, date: day.date }, call, { calibration, load_lb: load });
}

/** A lift the day can run: in the catalog, and not a barbell lift in a gym away from home. */
function runnable(state: State, slot: Slot, day: Day): SimExercise | null {
  const ex = exercise(slot.exercise_id);
  if (ex === undefined || (day.gym !== state.home && ex.loading_type === "barbell")) {
    return null;
  }
  return ex;
}

/**
 * Days since the AI's last update, as the app passes it: never, so the rules keep every lift moving between an
 * AI's updates and its accepted loads reset the start. (The math still holds for an AI that names quiet days.)
 */
function quietDays(): null {
  return null;
}

function lift(state: State, slot: Slot, day: Day & { readonly form: number }): LiftLog | null {
  const ex = runnable(state, slot, day);
  const calibration = calibrationOf(state, slot.exercise_id, day.date);
  if (ex === null || calibration === undefined) {
    return null;
  }
  recordFirstNumbers(state, { ...day, slot }, calibration);
  const { persona, random } = state;
  const context = {
    persona,
    random,
    slot,
    exercise: ex,
    gym: day.gym,
    steps: persona.unit === "kg" ? KG_STEPS : DEFAULT_STEPS,
    date: day.date,
    deload: isDeloadWeek(day.week),
    e1rm: (state.body.e1rm.get(slot.exercise_id) ?? 1) * day.form,
    calibration,
    ai_quiet_days: quietDays(),
  };
  return runLift(context, memoryOf(state, slot.exercise_id));
}

/** Runs the day and returns the lifts worked hard enough (true RPE 7 or more) to grow. */
export function workout(state: State, day: Day): Set<string> {
  const { random } = state;
  const form = 1 + random.normal(0.025) - (random.chance(0.05) ? 0.08 : 0);
  const worked = new Set<string>();
  let hard = false;
  for (const slot of day.slots) {
    const log = lift(state, slot, { ...day, form });
    if (log === null) {
      continue;
    }
    state.logs.push(log);
    hard ||= log.sets.some((s) => (s.rpe ?? 0) >= 9);
    if (log.first_true_rpe >= 7) {
      worked.add(slot.exercise_id);
    }
  }
  state.nearFailure += hard ? 1 : 0;
  return worked;
}
