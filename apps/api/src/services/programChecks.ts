// The errors and schedule warnings validate_program reports for one program:
// unknown exercises, prescriptions that don't fit the exercise's tracking, and
// dates and deloads outside the program. Equipment the gym doesn't list only
// warns: the lifter knows what they train on better than a list does.
import { RPE_VALUES } from "@topset/schema/primitives.ts";
import type { Prescription, ProgramDay, ProgramSpec } from "@topset/schema/program.ts";
import type { Target } from "@topset/schema/target.ts";
import { daysBetween } from "@topset/training/weeks.ts";
import type { Equipment } from "@topset/schema/equipment.ts";
import type { Tracking } from "@topset/schema/vocab.ts";
import { missingGear } from "@topset/training/gymGear.ts";
import { exerciseById, suggestExercises } from "./catalog.ts";
import type { Finding } from "./programNormalize.ts";
import { setMismatch } from "./programSets.ts";
import { dosed } from "./programWeeks.ts";
import { styleMismatch } from "./styleMismatch.ts";
import { weekErrors } from "./weekChecks.ts";

const REP_TARGETS = ["load", "pct_e1rm", "rpe", "bodyweight"] as const;

/** The target kinds that fit each way an exercise is logged. */
const FITS: Record<Tracking, readonly Target["kind"][]> = {
  weight_reps: REP_TARGETS,
  reps: REP_TARGETS,
  assisted_reps: [...REP_TARGETS, "assisted"],
  time: ["time"],
  weight_time: ["time"],
  weight_distance: ["distance"],
  distance_time: ["distance", "time"],
};

/** How each way of logging reads in a message. */
const LOGGED_IN: Record<Tracking, string> = {
  weight_reps: "reps",
  reps: "reps",
  assisted_reps: "reps",
  time: "time",
  weight_time: "time",
  weight_distance: "distance",
  distance_time: "distance and time",
};

const WITHOUT_REPS = new Set<Tracking>(["time", "weight_time", "weight_distance", "distance_time"]);
const isRpe = (value: number): boolean => RPE_VALUES.some((rpe) => rpe === value);

type Row = NonNullable<ReturnType<typeof exerciseById>>;
type Hit = Omit<Finding, "path"> & { readonly field?: string };

const isTimed = (exercise: Row): boolean => WITHOUT_REPS.has(exercise.tracking);

/** Each rule returns what is wrong with one prescription, or null. */
const RULES: readonly ((item: Prescription, exercise: Row) => Hit | null)[] = [
  (item, exercise) =>
    !isTimed(exercise) && item.reps === null
      ? { code: "reps_required", field: "reps", message: `${exercise.name} is logged in reps; give a rep range.` }
      : null,
  (item, exercise) =>
    FITS[exercise.tracking].includes(item.target.kind)
      ? null
      : {
          code: "target_mismatch",
          field: "target",
          message: `${exercise.name} is logged in ${LOGGED_IN[exercise.tracking]}; use a ${FITS[exercise.tracking].join(" or ")} target.`,
        },
  (item) =>
    item.scheme === "top_backoff" && item.backoff_pct === null
      ? { code: "backoff_missing", field: "backoff_pct", message: "A top + back-off scheme needs backoff_pct." }
      : null,
  styleMismatch,
  setMismatch,
  (item) =>
    item.rpe !== null && !(isRpe(item.rpe.min) && isRpe(item.rpe.max))
      ? { code: "rpe_out_of_range", field: "rpe", message: "RPE is a whole number from 6 to 10." }
      : null,
];

function unknown(item: Prescription, path: string): Finding {
  const names = suggestExercises(item.exercise_id, 3).map((row) => row.id);
  const hint = names.length > 0 ? ` Did you mean ${names.join(", ")}?` : " Call search_exercises.";
  return {
    code: "unknown_exercise",
    path: `${path}.exercise_id`,
    message: `No exercise "${item.exercise_id}".${hint}`,
  };
}

function ruleHits(item: Prescription, exercise: Row, path: string): Finding[] {
  const found: Finding[] = [];
  for (const rule of RULES) {
    const hit = rule(item, exercise);
    if (hit !== null) {
      found.push({
        code: hit.code,
        path: hit.field === undefined ? path : `${path}.${hit.field}`,
        message: hit.message,
      });
    }
  }
  return found;
}

function prescriptionErrors(item: Prescription, path: string): Finding[] {
  const exercise = exerciseById(item.exercise_id);
  if (exercise === undefined) {
    return [unknown(item, path)];
  }
  const written = ruleHits(item, exercise, path);
  const codes = new Set(written.map((hit) => hit.code));
  const weeks = (item.by_week ?? []).flatMap((dose, at) =>
    ruleHits(dosed(item, dose), exercise, `${path}.by_week[${at}]`).filter((hit) => !codes.has(hit.code)),
  );
  return [...written, ...weekErrors(item, path), ...weeks];
}

export interface CheckContext {
  /** The athlete's local date today. */
  readonly today: string;
}

function dateErrors(spec: ProgramSpec, today: string): Finding[] {
  const found: Finding[] = [];
  if (spec.start_on !== undefined && daysBetween(today, spec.start_on) < 0) {
    found.push({
      code: "start_in_past",
      path: "start_on",
      message: `start_on ${spec.start_on} has passed. Start today (${today}) or later.`,
    });
  }
  const late = spec.deload?.weeks.filter((week) => week > spec.weeks) ?? [];
  if (late.length > 0) {
    found.push({
      code: "deload_out_of_range",
      path: "deload.weeks",
      message: `Deload week ${late.join(", ")} is after week ${spec.weeks}.`,
    });
  }
  return found;
}

export function programErrors(spec: ProgramSpec, days: readonly ProgramDay[], context: CheckContext): Finding[] {
  const perSlot = days.flatMap((day, i) =>
    day.prescriptions.flatMap((item, j) => prescriptionErrors(item, `days[${i}].prescriptions[${j}]`)),
  );
  return [...dateErrors(spec, context.today), ...perSlot];
}

/** Days on the same weekday, and days the lifter doesn't train. */
export function scheduleWarnings(days: readonly ProgramDay[], schedule: readonly string[]): Finding[] {
  const found: Finding[] = [];
  const seen = new Set<string>();
  for (const [i, day] of days.entries()) {
    if (day.weekday === null) {
      continue;
    }
    if (seen.has(day.weekday)) {
      found.push({ code: "weekday_twice", path: `days[${i}].weekday`, message: `Two days fall on ${day.weekday}.` });
    }
    seen.add(day.weekday);
    if (schedule.length > 0 && !schedule.includes(day.weekday)) {
      found.push({
        code: "off_schedule_day",
        path: `days[${i}].weekday`,
        message: `${day.name} is on ${day.weekday}, which isn't one of your training days.`,
      });
    }
  }
  if (schedule.length > 0 && days.length > schedule.length) {
    found.push({
      code: "more_days_than_schedule",
      path: "days",
      message: `${days.length} days a week; you train ${schedule.length}.`,
    });
  }
  return found;
}

/** Lifts that need something the default gym doesn't list. */
export function equipmentWarnings(days: readonly ProgramDay[], equipment: readonly Equipment[] | null): Finding[] {
  if (equipment === null) {
    return [];
  }
  const owned = new Set(equipment);
  return days.flatMap((day, i) =>
    day.prescriptions.flatMap((item, j) => {
      const exercise = exerciseById(item.exercise_id);
      const missing = exercise === undefined ? [] : missingGear(exercise.equipment, owned);
      if (exercise === undefined || missing.length === 0) {
        return [];
      }
      const needs = missing.map((need) => need.replaceAll("_", " ")).join(", ");
      return [
        {
          code: "missing_equipment",
          path: `days[${i}].prescriptions[${j}]`,
          message: `${exercise.name} needs ${needs}, which your gym doesn't list.`,
        },
      ];
    }),
  );
}
