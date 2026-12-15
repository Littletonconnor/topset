// Training-methodology warnings validate_program adds: how much one session
// and one week give a muscle, how often a muscle is trained, rep ranges, RPE
// 10 under a barbell, and long blocks with no deload. Warnings, never errors:
// the lifter or their AI may choose otherwise.
import type { Prescription, ProgramDay, ProgramSpec } from "@topset/schema/program.ts";
import { exerciseById } from "./catalog.ts";
import { num, plural } from "./display.ts";
import { directGroups, groupSets, muscleSets, weeklyTotals } from "./muscleSets.ts";
import type { Finding } from "./programNormalize.ts";

/** Past this many hard sets for one muscle in a session, more sets add little. */
export const SESSION_MUSCLE_SETS = 10;
/** Past this many hard sets for one muscle in a week, Topset never generates more. */
export const WEEKLY_MUSCLE_SETS = 20;
/** Under this many hard sets a week, a muscle group gets less than the smallest dose that grows it. */
export const WEEKLY_GROUP_MIN_SETS = 4;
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
            message: `${muscle} gets ${num(sets)} hard sets on ${plural(trained, "day")} a week. Spread them over ${wanted} days or more.`,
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
            message: `${muscle} gets ${num(sets)} hard sets a week. Up to ${WEEKLY_MUSCLE_SETS} grows it nearly as well in less time.`,
          },
        ]
      : [],
  );
}

/** A group the program trains directly, but with fewer than 4 sets a week. */
function weeklyLow(days: readonly ProgramDay[]): Finding[] {
  const direct = directGroups(days);
  return [...weeklyTotals(days.map((day) => groupSets(day.prescriptions)))].flatMap(([group, sets]): Finding[] =>
    direct.has(group) && sets < WEEKLY_GROUP_MIN_SETS
      ? [
          {
            code: "weekly_volume_low",
            path: "days",
            message: `${group} gets ${num(sets)} hard sets a week. ${WEEKLY_GROUP_MIN_SETS} or more is the least that reliably grows it.`,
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

function deload(spec: ProgramSpec): Finding[] {
  const planned = spec.deload?.weeks.length ?? 0;
  return spec.weeks > DELOAD_AFTER_WEEKS && planned === 0
    ? [
        {
          code: "no_deload",
          path: "deload",
          message: `${spec.weeks} weeks with no deload. Plan one after every ${DELOAD_AFTER_WEEKS} weeks of work.`,
        },
      ]
    : [];
}

export function methodologyWarnings(spec: ProgramSpec, days: readonly ProgramDay[]): Finding[] {
  const perSlot = days.flatMap((day, i) =>
    day.prescriptions.flatMap((item, j) => prescriptionHits(spec, item, `days[${i}].prescriptions[${j}]`)),
  );
  const perDay = days.map((day) => muscleSets(day.prescriptions));
  return [
    ...sessionVolume(days),
    ...frequency(perDay),
    ...weeklyHigh(perDay),
    ...weeklyLow(days),
    ...perSlot,
    ...deload(spec),
  ];
}
