// A ramping program's coming week: each slot's sets and RPE as Topset works
// them out from the written week 1 and what the lifter logged so far in this
// run of weeks (packages/training's rampPlan, the same the app runs).
import type { Prescription, ProgramVersion } from "@topset/schema/program.ts";
import { blockWeek } from "@topset/training/periods.ts";
import type { BlockInput } from "@topset/training/periods.ts";
import { rampPlan } from "@topset/training/rampPlan.ts";
import type { RampedSlot } from "@topset/training/rampPlan.ts";
import type { SetInput } from "@topset/training/types.ts";
import { exerciseById } from "./catalog.ts";
import { rampedSets } from "./programSets.ts";
import type { LoggedSession } from "./history.ts";

export interface RampScope {
  readonly version: Pick<ProgramVersion, "days" | "weeks" | "deload" | "ramp">;
  readonly block: BlockInput | null;
  /** The program's completed sessions, oldest first. */
  readonly sessions: readonly LoggedSession[];
  readonly week: number | null;
}

/** Sets logged per block week and slot. */
function loggedByWeek(scope: RampScope): Map<string, SetInput[]> {
  const logged = new Map<string, SetInput[]>();
  for (const session of scope.sessions) {
    const week = blockWeek(scope.block, session.local_date);
    for (const entry of week === null ? [] : session.exercises) {
      if (entry.slot_key !== null) {
        const key = `${week}:${entry.slot_key}`;
        logged.set(key, [...(logged.get(key) ?? []), ...entry.sets]);
      }
    }
  }
  return logged;
}

/** Each slot's sets and RPE in the scope's week, or null when the program doesn't ramp. */
export function rampedWeek(scope: RampScope): ReadonlyMap<string, RampedSlot> | null {
  const { version, week } = scope;
  if (!version.ramp || week === null) {
    return null;
  }
  const logged = loggedByWeek(scope);
  return rampPlan({
    prescriptions: version.days
      .flatMap((day) => day.prescriptions)
      .map(({ slot_key, exercise_id, sets, reps, rpe, amrap_last, target }) => {
        const pct = target.kind === "pct_e1rm" ? target.pct : null;
        return { slot_key, exercise_id, sets, reps, rpe, amrap_last, pct };
      }),
    at: { week, weeks: version.weeks, deloads: version.deload?.weeks ?? [] },
    exercise: (id) => exerciseById(id),
    logged: (at, slotKey) => logged.get(`${at}:${slotKey}`),
  });
}

/** The slot as this week runs it. */
export function rampedSlot(slot: Prescription, ramped: ReadonlyMap<string, RampedSlot> | null): Prescription {
  const found = ramped?.get(slot.slot_key);
  if (found === undefined) {
    return slot;
  }
  const { percent, sets, rpe } = found;
  if (percent === undefined || slot.target.kind !== "pct_e1rm") {
    return { ...slot, sets, rpe };
  }
  const { pct, reps, amrap_last } = percent;
  return { ...slot, sets, rpe, reps, amrap_last, by_set: rampedSets(slot, percent), target: { ...slot.target, pct } };
}
