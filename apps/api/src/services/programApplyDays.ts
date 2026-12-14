// The ChangeOps that touch whole days or the program's rules: days added,
// removed or renamed, the deload, the length, the progression and the schedule.
import type { Prescription, ProgramDay } from "@topset/schema/program.ts";
import { unknownExercise, exerciseById } from "./catalog.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import type { Context, Handler, Op } from "./programApply.ts";
import { freeDayKey } from "./programKeys.ts";
import { deloadLine, progressionLine } from "./programDisplay.ts";
import { setSchedule } from "./programSchedule.ts";

function noDay(context: Context, key: string): Failure {
  return failure("invalid_input", {
    message: `changes[${context.index}]: no day with key "${key}" in this version.`,
    fix: "Use the keys get_program returns for the current version.",
  });
}

const updateDay: Handler<"update_day"> = (op, context) => {
  const day = context.state.days.find((d) => d.day_key === op.day_key);
  if (day === undefined) {
    return noDay(context, op.day_key);
  }
  const before = `${day.name} · ${day.weekday ?? "any day"}`;
  if (op.name !== undefined) {
    day.name = op.name;
  }
  if (op.weekday !== undefined) {
    day.weekday = op.weekday;
  }
  context.items.push({
    kind: "day_updated",
    where: day.name,
    slot_key: null,
    from: before,
    to: `${day.name} · ${day.weekday ?? "any day"}`,
  });
  return null;
};

const addDay: Handler<"add_day"> = (op, context) => {
  const unknown = op.day.prescriptions.find((item) => exerciseById(item.exercise_id) === undefined);
  if (unknown !== undefined) {
    return unknownExercise(unknown.exercise_id);
  }
  const taken = new Set(context.state.days.map((d) => d.day_key));
  const dayKey =
    op.day.day_key !== undefined && !taken.has(op.day.day_key) ? op.day.day_key : freeDayKey(op.day.name, taken);
  const prescriptions: Prescription[] = op.day.prescriptions.map((item, j) => ({
    ...item,
    slot_key: `${dayKey}.${j + 1}`,
  }));
  const day: ProgramDay = { day_key: dayKey, name: op.day.name, weekday: op.day.weekday, prescriptions };
  context.state.days.push(day);
  context.items.push({
    kind: "day_added",
    where: day.name,
    slot_key: null,
    from: null,
    to: `${day.name} · ${prescriptions.length} exercises`,
  });
  return null;
};

const removeDay: Handler<"remove_day"> = (op, context) => {
  const at = context.state.days.findIndex((d) => d.day_key === op.day_key);
  const day = context.state.days[at];
  if (day === undefined) {
    return noDay(context, op.day_key);
  }
  if (context.state.days.length === 1) {
    return failure("invalid_input", {
      message: "A program keeps at least one day.",
      fix: "Add a day before removing this one, or propose a new program.",
    });
  }
  context.state.days.splice(at, 1);
  context.items.push({
    kind: "day_removed",
    where: day.name,
    slot_key: null,
    from: `${day.name} · ${day.prescriptions.length} exercises`,
    to: null,
  });
  return null;
};

const setDeload: Handler<"set_deload"> = (op, context) => {
  const late = op.deload?.weeks.find((week) => week > context.state.weeks);
  if (late !== undefined) {
    return failure("invalid_input", {
      message: `Deload week ${late} is after week ${context.state.weeks}.`,
      fix: "Pick deload weeks inside the program, or set_weeks first.",
    });
  }
  context.items.push({
    kind: "deload_changed",
    where: "All days",
    slot_key: null,
    from: deloadLine(context.state.deload),
    to: deloadLine(op.deload),
  });
  context.state.deload = op.deload;
  return null;
};

const setWeeks: Handler<"set_weeks"> = (op, context) => {
  if (op.weeks < context.fromWeek) {
    return failure("invalid_input", {
      message: `The program can't end before week ${context.fromWeek}.`,
      fix: "Set weeks to the current week or later.",
    });
  }
  context.items.push({
    kind: "weeks_changed",
    where: "Program",
    slot_key: null,
    from: `${context.state.weeks} weeks`,
    to: `${op.weeks} weeks`,
  });
  context.state.weeks = op.weeks;
  if (context.state.deload !== null) {
    context.state.deload = { ...context.state.deload, weeks: context.state.deload.weeks.filter((w) => w <= op.weeks) };
  }
  if (context.state.deload?.weeks.length === 0) {
    context.state.deload = null;
  }
  return null;
};

const setProgression: Handler<"set_progression"> = (op, context) => {
  context.items.push({
    kind: "progression_changed",
    where: "All lifts",
    slot_key: null,
    from: progressionLine(context.state.progression),
    to: progressionLine(op.progression),
  });
  context.state.progression = op.progression;
  return null;
};

export type DayOp = Op<
  "update_day" | "add_day" | "remove_day" | "set_deload" | "set_weeks" | "set_progression" | "set_schedule"
>;

/** Applies one op that edits the days, the length or the progression of the plan. */
export function applyDayOp(op: DayOp, context: Context): Failure | null {
  switch (op.op) {
    case "update_day": {
      return updateDay(op, context);
    }
    case "add_day": {
      return addDay(op, context);
    }
    case "remove_day": {
      return removeDay(op, context);
    }
    case "set_deload": {
      return setDeload(op, context);
    }
    case "set_weeks": {
      return setWeeks(op, context);
    }
    case "set_progression": {
      return setProgression(op, context);
    }
    case "set_schedule": {
      return setSchedule(op, context);
    }
  }
}
