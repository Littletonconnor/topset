// Training-methodology warnings validate_program adds: how much one session
// and one week give a muscle, how often a muscle is trained, rep ranges, RPE
// 10 under a barbell, and long blocks with no deload. Warnings, never errors:
// the lifter or their AI may choose otherwise.
import type { Athlete } from "@topset/schema/athlete.ts";
import type { Prescription, ProgramDay, ProgramSpec } from "@topset/schema/program.ts";
import { exerciseById } from "./catalog.ts";
import { num, plural } from "./display.ts";
import { muscleSets, weeklyTotals } from "./muscleSets.ts";
import type { Finding } from "./programNormalize.ts";

type Experience = Athlete["experience"];

/** Past this many hard sets for one muscle in a session, more sets add little. */
export const SESSION_MUSCLE_SETS = 10;
/** Past this many hard sets for one muscle in a week, Topset never generates more. */
export const WEEKLY_MUSCLE_SETS = 20;
/** The rep window where hypertrophy is similar at any load. */
export const REP_WINDOW = { min: 5, max: 30 } as const;
/** A block longer than this many weeks wants a deload. */
export const DELOAD_AFTER_WEEKS = 5;
/** Frequency is judged for muscles with at least this many sets a week. */
const FREQUENCY_FROM_SETS = 6;

function sessionVolume(days: readonly ProgramDay[]): Finding[] {
  return days.flatMap((day, i) =>
    [...muscleSets(day.prescriptions)].flatMap(([muscle, sets]): Finding[] =>
      sets > SESSION_MUSCLE_SETS
        ? [
            {
              code: "session_volume_high",
              path: `days[${i}]`,
              message: `${day.name} gives ${muscle} ${num(sets)} hard sets. Up to ${SESSION_MUSCLE_SETS} a session works best; move the rest to another day.`,
            },
          ]
        : [],
    ),
  );
}

function frequency(perDay: readonly ReadonlyMap<string, number>[]): Finding[] {
  if (perDay.length < 2) {
    return [];
  }
  return [...weeklyTotals(perDay)].flatMap(([muscle, sets]): Finding[] => {
    const trained = perDay.filter((day) => (day.get(muscle) ?? 0) >= 1).length;
    const wanted = Math.max(2, Math.ceil(sets / SESSION_MUSCLE_SETS));
    return sets >= FREQUENCY_FROM_SETS && trained < wanted
      ? [
          {
            code: "frequency_low",
            path: "days",
            message: `The program has ${num(sets)} hard sets for ${muscle} on ${plural(trained, "day")} a week. Spread them over ${wanted} days or more.`,
          },
        ]
      : [];
  });
}

/** More than 20 sets a week for a muscle: past the range Topset builds, the lifter's call alone. */
function weeklyHigh(perDay: readonly ReadonlyMap<string, number>[]): Finding[] {
  return [...weeklyTotals(perDay)].flatMap(([muscle, sets]): Finding[] =>
    sets > WEEKLY_MUSCLE_SETS
      ? [
          {
            code: "weekly_volume_high",
            path: "days",
            message: `The program has ${num(sets)} hard sets a week for ${muscle}. Up to ${WEEKLY_MUSCLE_SETS} builds muscle nearly as well in less time.`,
          },
        ]
      : [],
  );
}

function prescriptionHits(spec: ProgramSpec, item: Prescription, path: string): Finding[] {
  const exercise = exerciseById(item.exercise_id);
  const found: Finding[] = [];
  const outside = item.reps !== null && (item.reps.min < REP_WINDOW.min || item.reps.max > REP_WINDOW.max);
  if (spec.goal !== "strength" && outside) {
    found.push({
      code: "reps_outside_window",
      path: `${path}.reps`,
      message: `Muscle grows alike from ${REP_WINDOW.min} to ${REP_WINDOW.max} reps a set; keep the range inside it.`,
    });
  }
  const barbellCompound = exercise?.loading_type === "barbell" && exercise.mechanic === "compound";
  if (barbellCompound && item.rpe !== null && item.rpe.max >= 10) {
    found.push({
      code: "rpe_10_barbell",
      path: `${path}.rpe`,
      message: `RPE 9 is the top for ${exercise.name}: a missed rep under a loaded bar costs more than the last rep gives.`,
    });
  }
  return found;
}

/** A new lifter deloads only when lifts stall, so their long blocks need no planned deload. */
function deload(spec: ProgramSpec, experience: Experience): Finding[] {
  const planned = spec.deload?.weeks.length ?? 0;
  return experience !== "new" && spec.weeks > DELOAD_AFTER_WEEKS && planned === 0
    ? [
        {
          code: "no_deload",
          path: "deload",
          message: `${spec.weeks} weeks with no deload. Plan one after every ${DELOAD_AFTER_WEEKS} weeks of work.`,
        },
      ]
    : [];
}

export function methodologyWarnings(
  spec: ProgramSpec,
  days: readonly ProgramDay[],
  experience: Experience = "intermediate",
): Finding[] {
  const perSlot = days.flatMap((day, i) =>
    day.prescriptions.flatMap((item, j) => prescriptionHits(spec, item, `days[${i}].prescriptions[${j}]`)),
  );
  const perDay = days.map((day) => muscleSets(day.prescriptions));
  return [...sessionVolume(days), ...frequency(perDay), ...weeklyHigh(perDay), ...perSlot, ...deload(spec, experience)];
}
