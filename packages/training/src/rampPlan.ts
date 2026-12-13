// One week of a ramping program: each slot's sets and RPE range, from the
// written program, the week, and what was logged in the run's earlier weeks.
// The API and the app both read the week through this, so they agree.
import { metTarget, rampedRpe, runOf, setRamp } from "./blockRamp.ts";
import type { RampSlot, RampWeek } from "./blockRamp.ts";
import type { Range, SetInput } from "./types.ts";

/** Fractional sets per muscle per week a ramp stops adding at. */
export const RAMP_WEEKLY_CAP = 20;

export interface RampPrescription {
  readonly slot_key: string;
  readonly exercise_id: string;
  readonly sets: number;
  readonly reps: Range | null;
  readonly rpe: Range | null;
}

export interface RampExercise {
  readonly mechanic: "compound" | "isolation";
  readonly loading_type: string;
  readonly primary_muscles: readonly string[];
  readonly secondary_muscles: readonly string[];
}

export interface RampPlanInput {
  /** Every slot of the program, in day order. */
  readonly prescriptions: readonly RampPrescription[];
  readonly at: RampWeek;
  readonly exercise: (id: string) => RampExercise | undefined;
  /** Working and warm-up sets logged in each earlier block week, by slot. */
  readonly logged: (week: number, slotKey: string) => readonly SetInput[] | undefined;
}

export interface RampedSlot {
  readonly sets: number;
  readonly rpe: Range | null;
}

function rpeIn(slot: RampPrescription, input: RampPlanInput, week: number): Range | null {
  const lift = input.exercise(slot.exercise_id);
  return slot.rpe === null || lift === undefined ? slot.rpe : rampedRpe(slot.rpe, lift, { ...input.at, week });
}

/** The slots that met their target in each earlier week of this run, oldest first. */
function metWeeks(input: RampPlanInput): string[][] {
  const run = runOf(input.at);
  if (run === null) {
    return [];
  }
  const weeks: string[][] = [];
  for (let week = input.at.week - run.index; week < input.at.week; week += 1) {
    weeks.push(
      input.prescriptions.flatMap((slot) => {
        const sets = input.logged(week, slot.slot_key);
        const target = { reps: slot.reps, rpe: rpeIn(slot, input, week) };
        return sets !== undefined && metTarget(target, sets) ? [slot.slot_key] : [];
      }),
    );
  }
  return weeks;
}

function rampSlots(input: RampPlanInput): RampSlot[] {
  return input.prescriptions.flatMap((slot) => {
    const lift = input.exercise(slot.exercise_id);
    return lift === undefined
      ? []
      : [
          {
            slot_key: slot.slot_key,
            sets: slot.sets,
            primary: lift.primary_muscles,
            secondary: lift.secondary_muscles,
          },
        ];
  });
}

/** Each slot's sets and RPE range in the week `input.at`. */
export function rampPlan(input: RampPlanInput): Map<string, RampedSlot> {
  const extra = setRamp({ slots: rampSlots(input), met: metWeeks(input), cap: RAMP_WEEKLY_CAP });
  return new Map(
    input.prescriptions.map((slot) => [
      slot.slot_key,
      { sets: slot.sets + (extra.get(slot.slot_key) ?? 0), rpe: rpeIn(slot, input, input.at.week) },
    ]),
  );
}
