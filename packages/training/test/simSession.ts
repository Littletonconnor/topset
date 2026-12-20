// What the simulation keeps per lift, and how a simulated workout starts a
// lift as the app does: the planned load (lighter after weeks away or in a
// deload week), the lifter's own pick when there is none, and the warm-ups.
import { calibratedLoad } from "../src/calibration/firstLoad.ts";
import type { Calibration } from "../src/calibration/types.ts";
import { snapLoad } from "../src/loads.ts";
import { afterLayoff } from "../src/progression/sessionStart.ts";
import type { Exposure, NextTargetResult, PrescriptionInput } from "../src/progression/types.ts";
import type { GymInput, LoadingType, SetInput, StepsInput } from "../src/types.ts";
import { startsFromFloor, warmUpSets } from "../src/warmups.ts";
import type { WarmUpSet } from "../src/warmups.ts";
import { DELOAD } from "./simProgram.ts";
import type { SimExercise, Slot } from "./simProgram.ts";
import { loadFor } from "./simLifter.ts";
import type { Persona } from "./simLifter.ts";
import type { Random } from "./simRandom.ts";
import { recordLayoff, recordWarmUps } from "./simRecord.ts";

/** What Topset knows about one lift between workouts, as the app keeps it. */
export interface LiftMemory {
  /** Newest first. */
  history: Exposure[];
  next: NextTargetResult | null;
  last_date: string | null;
}

export interface SessionContext {
  readonly persona: Persona;
  readonly random: Random;
  readonly slot: Slot;
  readonly exercise: SimExercise;
  readonly gym: GymInput;
  readonly steps: StepsInput;
  readonly date: string;
  readonly deload: boolean;
  /** Today's true e1RM for the lift, after the day's form. */
  readonly e1rm: number;
  readonly calibration: Calibration;
  readonly ai_quiet_days: number | null;
}

/** Everything the checks read about one lift's workout. */
export interface LiftLog {
  readonly lift: string;
  readonly kit: LoadingType;
  readonly date: string;
  readonly deload: boolean;
  readonly gym: GymInput;
  readonly state: Calibration["state"];
  /** Topset's planned load before the workout, and the reason it gave; null when the lifter picked. */
  readonly planned: number | null;
  readonly layoff: string | null;
  readonly start: number;
  readonly prescription: PrescriptionInput;
  readonly warmups: readonly WarmUpSet[];
  readonly sets: readonly SetInput[];
  readonly first_true_rpe: number;
  readonly moves: readonly string[];
  readonly result: NextTargetResult;
  /** The load a well-coached lifter would use today: the bottom of the reps at the top RPE. */
  readonly ideal: number;
  /** The most the lifter could lift for the bottom of the reps today, to failure. */
  readonly capacity: number;
  /** The load calibration would suggest before the workout; null for lifts not loaded by weight. */
  readonly suggested: number | null;
}

function snap(load: number, context: SessionContext, mode: "down" | "up" | "nearest" = "down"): number {
  return snapLoad(load, { loadingType: context.exercise.loading_type, gym: context.gym, mode });
}

/** The lifter's own pick for a lift Topset has no load for. */
function pick(context: SessionContext): number {
  const { exercise, slot, random, persona } = context;
  if (exercise.tracking === "reps") {
    return 0;
  }
  const reps = slot.prescription.reps?.min ?? 8;
  if (exercise.tracking === "assisted_reps") {
    const moved = loadFor(context.e1rm, reps, 3) * random.between(0.85, 1.05);
    return Math.max(0, snap(persona.bodyweight_lb - moved, context, "nearest"));
  }
  return snap(loadFor(context.e1rm, reps, 3) * random.between(0.7, 1.1), context);
}

export function startLoad(context: SessionContext, memory: LiftMemory) {
  const planned = memory.next?.load_lb ?? null;
  if (planned === null) {
    return { planned, start: pick(context), layoff: null };
  }
  let start = planned;
  let layoff: string | null = null;
  if (memory.last_date !== null) {
    const kit = {
      loading_type: context.exercise.loading_type,
      gym: context.gym,
      assisted: context.exercise.tracking === "assisted_reps",
    };
    const dates = { last: memory.last_date, today: context.date, age: context.persona.age };
    const back = afterLayoff(planned, dates, kit);
    recordLayoff({ lift: context.exercise.id, date: context.date }, { load_lb: planned, dates, kit }, back);
    start = back.load_lb;
    layoff = back.because;
  }
  if (context.deload) {
    // Lighter means more help on an assisted lift.
    const assisted = context.exercise.tracking === "assisted_reps";
    const factor = assisted ? 1 - DELOAD.load_pct / 100 : 1 + DELOAD.load_pct / 100;
    start = snap(start * factor, context, assisted ? "up" : "down");
  }
  return { planned, start, layoff };
}

export function ideal(context: SessionContext): number {
  const { slot, exercise, persona } = context;
  const fresh = loadFor(context.e1rm, slot.prescription.reps?.min ?? 8, 10 - (slot.prescription.rpe?.max ?? 8));
  if (exercise.tracking === "assisted_reps") {
    return Math.max(0, persona.bodyweight_lb - fresh);
  }
  return exercise.tracking === "reps" ? 0 : fresh;
}

/** The heaviest load for the bottom of the reps today, to failure. */
export function capacity(context: SessionContext): number {
  const reps = context.slot.prescription.reps?.min ?? 8;
  return context.exercise.tracking === "weight_reps" ? loadFor(context.e1rm, reps, 0) : 0;
}

/** What calibration would start a weighted lift at. */
export function suggested(context: SessionContext): number | null {
  const { slot, exercise, calibration } = context;
  if (exercise.tracking !== "weight_reps") {
    return null;
  }
  const target = { reps: slot.prescription.reps?.min ?? 8, rpe: slot.prescription.rpe?.max ?? 8 };
  return calibratedLoad(calibration, target, { exercise, gym: context.gym });
}

export function warmups(context: SessionContext, start: number): WarmUpSet[] {
  const { exercise, slot, calibration } = context;
  const input = {
    working_lb: start,
    reps: slot.prescription.reps?.max ?? 8,
    loading_type: exercise.loading_type,
    tracking: exercise.tracking,
    mechanic: exercise.mechanic,
    from_floor: startsFromFloor(exercise.id, exercise.movement_pattern, exercise.loading_type),
    warm: false,
    calibrating: calibration.state !== "calibrated",
    gym: context.gym,
  };
  const sets = warmUpSets(input);
  recordWarmUps({ lift: exercise.id, date: context.date }, input, sets);
  return sets;
}
