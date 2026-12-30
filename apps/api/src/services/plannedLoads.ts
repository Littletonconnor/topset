// The load each lift of a planned day would run at: its next target, the same
// one get_program shows, so an off day's diff can say what goes on the bar.
import type { Athlete } from "@topset/schema/athlete.ts";
import type { ProgramDay } from "@topset/schema/program.ts";
import { blockWeek } from "@topset/training/periods.ts";
import type { LiftHistory } from "@topset/training/exposures.ts";
import type { Caller, Deps } from "./caller.ts";
import { historyOf } from "./history.ts";
import { liftCalibrations, nearFailureSessions } from "./liftCalibration.ts";
import { blockOf } from "./periods.ts";
import { rampedWeek } from "./programRamp.ts";
import { slotInWeek } from "./programWeeks.ts";
import { lighterDays, slotTarget } from "./programSlots.ts";
import { loadDayAdjustments } from "./dayAdjustments.ts";
import { programSessions } from "./programView.ts";
import type { ActiveProgram } from "./programs.ts";
import type { Setup } from "./setup.ts";

export interface PlannedDay {
  readonly found: ActiveProgram;
  readonly day: ProgramDay;
  /** The date the session is planned on, which sets its week and any deload. */
  readonly date: string;
  readonly athlete: Athlete;
  readonly today: string;
  readonly setup: Setup;
}

export interface PlannedLoads {
  /** Each slot's planned load in pounds, by slot key. Bodyweight and unloaded slots are left out. */
  readonly loads: ReadonlyMap<string, number>;
  /** The history they were read from. */
  readonly lifts: LiftHistory;
}

export async function plannedLoads(deps: Deps, caller: Caller, plan: PlannedDay): Promise<PlannedLoads> {
  const { found, day } = plan;
  const block = blockOf(found);
  const [loaded, adjustments] = await Promise.all([
    programSessions(deps, caller, { found, today: plan.today }),
    loadDayAdjustments(deps, caller, found.program.id),
  ]);
  const week = blockWeek(block, plan.date);
  const calibrations = liftCalibrations(
    day.prescriptions.map((slot) => slot.exercise_id),
    { athlete: plan.athlete, sessions: loaded.all, nearFailure: nearFailureSessions(loaded.all), asOf: plan.today },
  );
  const context = {
    today: plan.today,
    version: found.version,
    setup: plan.setup,
    lifts: historyOf(loaded.all),
    sessions: loaded.program,
    block,
    nextWeek: week,
    calibrations,
    experience: plan.athlete.experience,
    lighterDays: lighterDays(adjustments),
  };
  const ramped = rampedWeek({ version: found.version, block, sessions: loaded.program, week });
  const loads = new Map<string, number>();
  for (const written of day.prescriptions) {
    const load = slotTarget(slotInWeek(written, { week, ramped }), context)?.load_lb ?? null;
    if (load !== null && load > 0) {
      loads.set(written.slot_key, load);
    }
  }
  return { loads, lifts: context.lifts };
}
