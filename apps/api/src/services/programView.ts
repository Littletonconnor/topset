// get_program: the program as it stands, where the lifter is in it, each
// slot's next target, and the stable keys an AI addresses changes by.
import type { GetProgramInput, GetProgramOutput } from "@topset/schema/mcp/readPlan.ts";
import type { z } from "zod";
import type { Caller, Deps } from "./caller.ts";
import { exerciseById } from "./catalog.ts";
import { exerciseNames } from "./customExercises.ts";
import { findProgram } from "./findProgram.ts";
import { num } from "./display.ts";
import { isFailure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { historyOf, loadSessions } from "./history.ts";
import { blockOf } from "./periods.ts";
import { adherence } from "@topset/training/adherence.ts";
import { formatDay } from "@topset/training/display.ts";
import { blockRuns, isEasyDay } from "@topset/training/blockRuns.ts";
import { loadDayAdjustments } from "./dayAdjustments.ts";
import { phaseList } from "./programSeries.ts";
import { plannedDays, plannedInputs } from "./plan.ts";
import { adjustedDays } from "./programAdjustments.ts";
import { easyLine, positionOf } from "./programPosition.ts";
import { programHeader } from "./programHeader.ts";
import { weeksLine } from "./programDisplay.ts";
import { programProposals } from "./programProposals.ts";
import { lighterDays, prescriptionLine, slotNext } from "./programSlots.ts";
import type { SlotContext } from "./programSlots.ts";
import type { ActiveProgram } from "./programs.ts";
import { envelope } from "./readContext.ts";

import { getSetup, setupCaveats } from "./setup.ts";
import { rampedWeek } from "./programRamp.ts";
import { slotInWeek } from "./programWeeks.ts";
import type { RampedSlot } from "@topset/training/rampPlan.ts";
import { liftCalibrations, nearFailureSessions } from "./liftCalibration.ts";
import type { Setup } from "./setup.ts";

type Output = z.input<typeof GetProgramOutput>;

/** "Week 3 of 4", after "Phase 1 of 3, Build." in a program with phases. */
function weekLine({ program: { phase }, version }: ActiveProgram, week: number | null): string {
  const at = week === null ? "Not started" : `Week ${week} of ${version.weeks}`;
  return phase === null ? at : `Phase ${phase.number} of ${phase.of}, ${phase.name}. ${at}`;
}

function headlineOf(found: ActiveProgram, week: number | null, today: string): string {
  const { program, version } = found;
  const block = blockOf(found);
  const { started_on: start, ended_on: end } = program;
  if (program.status !== "active" && start !== null && end !== null) {
    return `${program.name}, version ${version.number}. Ran ${formatDay(start)} – ${formatDay(end)}.`;
  }
  const easy = block !== null && isEasyDay(blockRuns(block.start, block.resumes), today);
  const where = weekLine(found, week);
  if (easy && week !== null) {
    return `${program.name}, version ${version.number}. ${easyLine(week, version.weeks)}.`;
  }
  const deload = version.deload?.weeks.find((w) => week === null || w >= week);
  const tail = deload === undefined ? "" : `; deload in week ${deload}`;
  return `${program.name}, version ${version.number}. ${where}${tail}.`;
}

type DaysContext = SlotContext & {
  detail: "outline" | "full";
  ramped: ReadonlyMap<string, RampedSlot> | null;
  week: number | null;
  setup: Setup;
  names: ReadonlyMap<string, string>;
};

function daysOf(found: ActiveProgram, slots: DaysContext) {
  return found.version.days.map((day) => ({
    day_key: day.day_key,
    name: day.name,
    weekday: day.weekday,
    slots: day.prescriptions.map((written) => {
      const slot = slotInWeek(written, slots);
      const exercise = exerciseById(slot.exercise_id);
      return {
        slot_key: slot.slot_key,
        exercise: { id: slot.exercise_id, name: slots.names.get(slot.exercise_id) ?? slot.exercise_id },
        prescription: prescriptionLine(slot, exercise, slots.setup),
        ...((written.by_week ?? []).length === 0 ? {} : { weeks: weeksLine(written.by_week, written.amrap_last) }),
        next: slotNext(slot, slots),
        ...(slots.detail === "full" ? { full: written } : {}),
      };
    }),
  }));
}

/** The program's own sessions: completed, since it started, on one of its days. */
export async function programSessions(deps: Deps, caller: Caller, scope: { found: ActiveProgram; today: string }) {
  const start = scope.found.program.started_on;
  if (start === null) {
    return { all: [], program: [] };
  }
  const dayKeys = new Set(scope.found.version.days.map((day) => day.day_key));
  const loaded = await loadSessions(deps, caller, { exerciseIds: null, to: scope.today });
  return {
    all: loaded,
    program: loaded.filter((s) => s.local_date >= start && s.day_key !== null && dayKeys.has(s.day_key)),
  };
}

/** A lift of the lifter's own that they have since deleted gets no next target; says which, by name. */
function outsideCatalog(ids: readonly string[], names: ReadonlyMap<string, string>): string[] {
  const unknown = [...new Set(ids.filter((id) => exerciseById(id) === undefined))].map((id) => names.get(id) ?? id);
  return unknown.length === 0 ? [] : [`No next targets for deleted exercises: ${unknown.join(", ")}.`];
}

/** The lifts swapped in for one dated day. */
const swappedIn = (adjustments: Awaited<ReturnType<typeof loadDayAdjustments>>): string[] =>
  adjustments.flatMap((a) => a.changes.flatMap((op) => (op.op === "swap_exercise" ? [op.exercise_id] : [])));

export async function programView(
  deps: Deps,
  caller: Caller,
  input: z.output<typeof GetProgramInput>,
): Promise<Output | Failure> {
  const asked = await findProgram(deps, caller, input.program_id);
  if (isFailure(asked)) {
    return asked;
  }
  const { context, found, past, until } = asked;
  const [setup, adjustments] = await Promise.all([
    getSetup(deps, caller),
    loadDayAdjustments(deps, caller, found.program.id),
  ]);
  const block = blockOf(found);
  const scope = block === null ? null : { version: found.version, block, adjustments };
  const exerciseIds = found.version.days.flatMap((day) => day.prescriptions.map((slot) => slot.exercise_id));
  const [loaded, names, proposals, phases] = await Promise.all([
    programSessions(deps, caller, { found, today: until }),
    exerciseNames(deps, caller, [...exerciseIds, ...swappedIn(adjustments)]),
    programProposals(deps, caller, {
      programId: found.program.id,
      versionId: found.version.id,
      tz: context.athlete.tz,
    }),
    phaseList(deps, caller, found),
  ]);
  const { program: sessions, all } = loaded;
  const lifts = historyOf(all);
  const { week, nextWeek, position } = positionOf(scope, sessions, context);
  // From the program's first day, whose weeks pair planned and logged days.
  const from = block?.start ?? context.today;
  const planned = scope === null ? [] : plannedInputs(plannedDays(scope, { from, to: until }));
  const done = adherence({ planned, sessions, from, to: until, as_of: context.today, week_from: from, block });
  const known = { athlete: context.athlete, sessions: all, nearFailure: nearFailureSessions(all), asOf: context.today };
  const calibrations = liftCalibrations(exerciseIds, known);
  const { today } = context;
  const { experience } = context.athlete;
  const slots = { today, version: found.version, setup, lifts, sessions, block, nextWeek, calibrations, experience };
  const at = nextWeek ?? week;
  const ramped = rampedWeek({ version: found.version, block, sessions, week: at });
  const shown = { ...slots, lighterDays: lighterDays(adjustments), detail: input.detail, names, ramped, week: at };
  const caveats = [...setupCaveats(setup), ...outsideCatalog(exerciseIds, names)];
  return {
    ...envelope(context, { headline: headlineOf(found, week, context.today), caveats }),
    program: programHeader(found),
    position: found.program.ended_on === null ? position : null,
    adherence: {
      block: done.display,
      sessions: `${num(done.sessions_done)} of ${num(done.sessions_planned)}`,
    },
    days: daysOf(found, shown),
    adjusted: scope === null ? [] : adjustedDays(scope, week ?? 1, names),
    proposals,
    phases,
    past,
  };
}
