// get_program: the program as it stands, where the lifter is in it, each
// slot's next target, and the stable keys an AI addresses changes by.
import type { ProgramID } from "@topset/schema/ids.ts";
import type { GetProgramInput, GetProgramOutput } from "@topset/schema/mcp/readPlan.ts";
import type { z } from "zod";
import type { Caller, Deps } from "./caller.ts";
import { exerciseById } from "./catalog.ts";
import { exerciseNames } from "./customExercises.ts";
import { num } from "./display.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { historyOf, loadSessions } from "./history.ts";
import type { LoggedSession } from "./history.ts";
import { blockWeek } from "@topset/training/periods.ts";
import { blockOf } from "./periods.ts";
import { adherence } from "@topset/training/adherence.ts";
import { loadDayAdjustments } from "./dayAdjustments.ts";
import { nextUndone, plannedDays, plannedInputs } from "./plan.ts";
import { adjustedDays } from "./programAdjustments.ts";
import { programHeader } from "./programHeader.ts";
import type { PlanScope } from "./plan.ts";
import { programProposals } from "./programProposals.ts";
import { prescriptionLine, slotNext } from "./programSlots.ts";
import type { SlotContext } from "./programSlots.ts";
import { getActiveProgram, getProgram } from "./programs.ts";
import type { ActiveProgram } from "./programs.ts";
import { envelope, readContext } from "./readContext.ts";
import type { ReadContext } from "./readContext.ts";
import { getSetup, setupCaveats } from "./setup.ts";
import { rampedSlot, rampedWeek } from "./programRamp.ts";
import type { RampedSlot } from "@topset/training/rampPlan.ts";
import { liftCalibrations, nearFailureSessions } from "./liftCalibration.ts";
import type { Setup } from "./setup.ts";

type Output = z.input<typeof GetProgramOutput>;

/** The next planned session not yet done, within two weeks. */
function nextSession(scope: PlanScope, sessions: readonly LoggedSession[], today: string) {
  const next = nextUndone(scope, sessions, today);
  return next === null ? null : { date: next.date, day_key: next.dayKey, name: next.name, week: next.week };
}

function headlineOf(found: ActiveProgram, week: number | null): string {
  const { program, version } = found;
  const where = week === null ? "Not started" : `Week ${week} of ${version.weeks}`;
  const deload = version.deload?.weeks.find((w) => week === null || w >= week);
  const tail = deload === undefined ? "" : `; deload in week ${deload}`;
  return `${program.name}, version ${version.number}. ${where}${tail}.`;
}

type DaysContext = SlotContext & {
  detail: "outline" | "full";
  ramped: ReadonlyMap<string, RampedSlot> | null;
  setup: Setup;
  names: ReadonlyMap<string, string>;
};

function daysOf(found: ActiveProgram, slots: DaysContext) {
  return found.version.days.map((day) => ({
    day_key: day.day_key,
    name: day.name,
    weekday: day.weekday,
    slots: day.prescriptions.map((written) => {
      const slot = rampedSlot(written, slots.ramped);
      const exercise = exerciseById(slot.exercise_id);
      return {
        slot_key: slot.slot_key,
        exercise: { id: slot.exercise_id, name: slots.names.get(slot.exercise_id) ?? slot.exercise_id },
        prescription: prescriptionLine(slot, exercise, slots.setup),
        next: slotNext(slot, slots),
        ...(slots.detail === "full" ? { full: written } : {}),
      };
    }),
  }));
}

async function findProgram(deps: Deps, caller: Caller, id: ProgramID | undefined): Promise<ActiveProgram | Failure> {
  const found = id === undefined ? await getActiveProgram(deps, caller) : await getProgram(deps, caller, id);
  if (found !== null) {
    return found;
  }
  return id === undefined
    ? failure("not_found", {
        message: "The lifter has no active program.",
        fix: "Read get_athlete, then build one with validate_program and propose_program.",
      })
    : failure("not_found", {
        message: `No program with id ${id}.`,
        fix: "Leave out program_id for the active program.",
      });
}

function positionOf(scope: PlanScope | null, sessions: readonly LoggedSession[], context: ReadContext) {
  if (scope === null) {
    return { week: null, nextWeek: null, position: null };
  }
  const week = blockWeek(scope.block, context.today);
  const next = nextSession(scope, sessions, context.today);
  const nextSessionLine = next === null ? null : { date: next.date, day_key: next.day_key, name: next.name };
  return {
    week,
    nextWeek: next?.week ?? null,
    position: week === null ? null : { week, of: scope.version.weeks, next_session: nextSessionLine },
  };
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

/** The lifter's own exercises get no next target yet; says which, by name. */
function outsideCatalog(ids: readonly string[], names: ReadonlyMap<string, string>): string[] {
  const unknown = [...new Set(ids.filter((id) => exerciseById(id) === undefined))].map((id) => names.get(id) ?? id);
  return unknown.length === 0 ? [] : [`No next targets for exercises outside the catalog: ${unknown.join(", ")}.`];
}

export async function programView(
  deps: Deps,
  caller: Caller,
  input: z.output<typeof GetProgramInput>,
): Promise<Output | Failure> {
  const found = await findProgram(deps, caller, input.program_id);
  if ("error" in found) {
    return found;
  }
  const [context, setup, adjustments] = await Promise.all([
    readContext(deps, caller),
    getSetup(deps, caller),
    loadDayAdjustments(deps, caller, found.program.id),
  ]);
  const block = blockOf(found);
  const scope = block === null ? null : { version: found.version, block, adjustments };
  const loaded = await programSessions(deps, caller, { found, today: context.today });
  const sessions = loaded.program;
  const lifts = historyOf(loaded.all);
  const { week, nextWeek, position } = positionOf(scope, sessions, context);
  // From the program's first day, whose weeks pair planned and logged days.
  const from = block?.start ?? context.today;
  const planned = scope === null ? [] : plannedInputs(plannedDays(scope, { from, to: context.today }));
  const done = adherence({ planned, sessions, from, to: context.today, as_of: context.today, week_from: from, block });
  const exerciseIds = found.version.days.flatMap((day) => day.prescriptions.map((slot) => slot.exercise_id));
  const swapIds = adjustments.flatMap((a) =>
    a.changes.flatMap((op) => (op.op === "swap_exercise" ? [op.exercise_id] : [])),
  );
  const names = await exerciseNames(deps, caller, [...exerciseIds, ...swapIds]);
  const calibrations = liftCalibrations(exerciseIds, {
    athlete: context.athlete,
    sessions: loaded.all,
    nearFailure: nearFailureSessions(loaded.all),
    asOf: context.today,
  });
  const experience = context.athlete.experience;
  const slots = { version: found.version, setup, lifts, sessions, block, nextWeek, calibrations, experience };
  const ramped = rampedWeek({ version: found.version, block, sessions, week: nextWeek ?? week });
  const shown = { ...slots, detail: input.detail, names, ramped };
  const caveats = [...setupCaveats(setup), ...outsideCatalog(exerciseIds, names)];
  return {
    ...envelope(context, { headline: headlineOf(found, week), caveats }),
    program: programHeader(found),
    position,
    adherence: {
      block: done.display,
      sessions: `${num(done.sessions_done)} of ${num(done.sessions_planned)}`,
    },
    days: daysOf(found, shown),
    adjusted: scope === null ? [] : adjustedDays(scope, week ?? 1, names),
    proposals: await programProposals(deps, caller, {
      programId: found.program.id,
      versionId: found.version.id,
      tz: context.athlete.tz,
    }),
  };
}
