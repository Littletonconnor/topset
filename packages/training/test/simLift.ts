// One lift in one simulated workout, in the order the app runs it: start
// load, warm-ups, working sets that move while the lift finds its weight, a
// lighter-day offer on a known lift, then the next target from the history.
import { nextSetLoad } from "../src/progression/inSession.ts";
import { historyPace } from "../src/progression/pace.ts";
import { nextTarget } from "../src/progression/nextTarget.ts";
import { offDayOffer } from "../src/progression/sessionStart.ts";
import type { NextTargetResult, ProgressionRule } from "../src/progression/types.ts";
import type { SetInput } from "../src/types.ts";
import { DELOAD } from "./simProgram.ts";
import { liftSet } from "./simLifter.ts";
import { recordNextTarget, recordOffDay, recordSetToSet } from "./simRecord.ts";
import { capacity, ideal, startLoad, suggested, warmups } from "./simSession.ts";
import type { LiftLog, LiftMemory, SessionContext } from "./simSession.ts";

const FATIGUE_PER_SET = 0.02;

interface Running {
  load: number;
  adjustments: number;
  settled: boolean;
  /** Fewer reps to aim for after a hard set, or null for the plan's. */
  aim: number | null;
  firstTrueRpe: number;
  readonly moves: string[];
  readonly sets: SetInput[];
}

function onTarget(set: SetInput, context: SessionContext): boolean {
  const { reps, rpe } = context.slot.prescription;
  if (reps === null || set.rpe === null || set.reps === null) {
    return false;
  }
  const target = rpe ?? { min: 7, max: 9 };
  const short = Math.max(0, reps.min - set.reps);
  const open = set.rpe <= 6 && set.reps >= reps.max ? 1 : 0;
  const under = short > 0 ? 0 : Math.max(0, target.min - set.rpe + open);
  return short + Math.max(0, set.rpe - target.max) < 2 && under < 2;
}

/** The app's in-session move: a hard set eases the next one, and a light one raises it while the lift finds its weight. */
function moveNextSet(context: SessionContext, run: Running, set: SetInput): void {
  const first = run.sets.length === 1;
  const { reps, rpe } = context.slot.prescription;
  if (reps === null || set.reps === null) {
    return;
  }
  const kit = {
    loading_type: context.exercise.loading_type,
    gym: context.gym,
    assisted: context.exercise.tracking === "assisted_reps",
  };
  const target = { reps, rpe: rpe ?? { min: 7, max: 9 } };
  const input = {
    load_lb: run.load,
    set: { reps: set.reps, rpe: set.rpe },
    target,
    first,
    learning: context.calibration.state !== "calibrated",
    adjustments: run.adjustments,
    settled: run.settled,
  };
  const moved = nextSetLoad(input, kit);
  recordSetToSet({ lift: context.exercise.id, date: context.date }, { input, kit }, moved);
  run.settled ||= onTarget(set, context);
  if (moved.because !== null) {
    run.moves.push(moved.because);
    run.adjustments += moved.load_lb === run.load ? 0 : 1;
    run.load = moved.load_lb;
    run.aim = moved.reps ?? run.aim;
  }
}

/** A lighter day offered after a heavy first set on a lift Topset knows; the lifter takes it most days. */
function lighterDay(context: SessionContext, run: Running, set: SetInput): void {
  const { calibration, exercise, random } = context;
  if (calibration.state === "finding" || set.rpe === null || set.reps === null || set.load_lb === null) {
    return;
  }
  const kit = {
    loading_type: exercise.loading_type,
    gym: context.gym,
    assisted: exercise.tracking === "assisted_reps",
  };
  const first = { load_lb: set.load_lb, reps: set.reps, rpe: set.rpe };
  const lift = { planned_lb: run.load, e1rm_lb: calibration.e1rm_lb };
  const offer = offDayOffer(lift, first, kit);
  recordOffDay({ lift: exercise.id, date: context.date }, { lift, first_set: first, kit }, offer);
  if (offer !== null && random.chance(0.7)) {
    run.moves.push(offer.because ?? "");
    run.load = offer.load_lb;
  }
}

/** The reps the lifter aims for: the top of the range, or more when Topset's reason asks ("Aim for 12"). */
function aim(context: SessionContext, memory: LiftMemory): { min: number; max: number } {
  const reps = context.slot.prescription.reps ?? { min: 8, max: 8 };
  const asked = Number(/Aim for (\d+)/.exec(memory.next?.because ?? "")?.[1] ?? 0);
  return { min: reps.min, max: Math.max(reps.max, asked) };
}

function workingSets(context: SessionContext, start: number, reps: { min: number; max: number }): Running {
  const { persona, slot, random, exercise } = context;
  const count = slot.prescription.sets + (context.deload ? DELOAD.sets_delta : 0);
  const run: Running = { load: start, adjustments: 0, settled: false, aim: null, firstTrueRpe: 0, moves: [], sets: [] };
  for (let i = 0; i < count; i += 1) {
    const attempt = {
      load_lb: run.load,
      reps: { min: reps.min, max: run.aim ?? reps.max },
      rpe: slot.prescription.rpe,
      e1rm: context.e1rm * (1 - FATIGUE_PER_SET * i),
      tracking: exercise.tracking,
      bodyweight: persona.bodyweight_lb,
    };
    const { set, trueRpe } = liftSet(persona, attempt, random);
    run.sets.push(set);
    const before = run.moves.length;
    moveNextSet(context, run, set);
    if (i === 0) {
      run.firstTrueRpe = trueRpe;
      // Offered only when the set-to-set rule left the load alone.
      if (run.moves.length === before) {
        lighterDay(context, run, set);
      }
    }
  }
  return run;
}

const RULES: Readonly<Record<SessionContext["persona"]["rule"], ProgressionRule>> = {
  double: { kind: "double", miss_limit: 2, miss_action: "hold" },
  ai: { kind: "ai", fallback: "double" },
  fixed: { kind: "fixed" },
};

/** The next target, from the history with today first, as the app runs it when the workout finishes. */
function next(
  context: SessionContext,
  memory: LiftMemory,
  loads: { planned: number | null; start: number },
): NextTargetResult {
  const { slot, exercise } = context;
  const { planned, start } = loads;
  const base = {
    prescription: {
      ...slot.prescription,
      target: planned === null ? ({ kind: "rpe" } as const) : ({ kind: "load", load_lb: start } as const),
    },
    exercise,
    history: memory.history,
  };
  const input = {
    ...base,
    pace_pct_per_week: historyPace(base, context.persona.experience, exercise.mechanic),
    rule: RULES[context.persona.rule],
    current_load_lb: planned === null ? null : start,
    gym: context.gym,
    steps: context.steps,
    calibration_state: context.calibration.state,
    ai_quiet_days: context.ai_quiet_days,
    ai_name: "Claude",
  };
  const result = nextTarget(input);
  recordNextTarget({ lift: exercise.id, date: context.date }, input, result);
  return result;
}

/** Runs the lift, records it in `memory` and returns what the checks read. */
export function runLift(context: SessionContext, memory: LiftMemory): LiftLog {
  const guess = suggested(context);
  const { planned, start, layoff } = startLoad(context, memory);
  const warm = warmups(context, start);
  const run = workingSets(context, start, aim(context, memory));
  const warmSets = warm.map((w): SetInput => ({ type: "warmup", load_lb: w.load_lb, reps: w.reps, rpe: null }));
  memory.history.unshift({ local_date: context.date, sets: [...warmSets, ...run.sets], deload: context.deload });
  const result = next(context, memory, { planned, start });
  memory.next = result;
  memory.last_date = context.date;
  return {
    lift: context.exercise.id,
    kit: context.exercise.loading_type,
    date: context.date,
    deload: context.deload,
    gym: context.gym,
    state: context.calibration.state,
    planned,
    layoff,
    start,
    prescription: context.slot.prescription,
    warmups: warm,
    sets: run.sets,
    first_true_rpe: run.firstTrueRpe,
    moves: run.moves,
    result,
    ideal: ideal(context),
    capacity: capacity(context),
    suggested: guess,
  };
}
