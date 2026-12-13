// Training-methodology warnings validate_program adds: how much one session
// gives a muscle, how often a muscle is trained, rep ranges, RPE 10 under a
// barbell, and long blocks with no deload. Warnings, never errors: the
// lifter or their AI may choose otherwise.
import type { Prescription, ProgramDay, ProgramSpec } from "@topset/schema/program.ts";
import type { MuscleGroup } from "@topset/schema/vocab.ts";
import { muscleCredits } from "@topset/training/muscles.ts";
import { exerciseById } from "./catalog.ts";
import { num, plural } from "./display.ts";
import type { Finding } from "./programNormalize.ts";

/** Past this many hard sets for one muscle group in a session, more sets add little. */
export const SESSION_GROUP_SETS = 10;
/** The rep window where hypertrophy is similar at any load. */
export const REP_WINDOW = { min: 5, max: 30 } as const;
/** A block longer than this many weeks wants a deload. */
export const DELOAD_AFTER_WEEKS = 5;
/** Frequency is judged for groups with at least this many sets a week. */
const FREQUENCY_FROM_SETS = 6;

function groupSets(prescriptions: readonly Prescription[]): Map<MuscleGroup, number> {
  const totals = new Map<MuscleGroup, number>();
  for (const item of prescriptions) {
    const exercise = exerciseById(item.exercise_id);
    if (exercise === undefined) {
      continue;
    }
    for (const [group, credit] of muscleCredits(exercise).groups) {
      totals.set(group, (totals.get(group) ?? 0) + credit * item.sets);
    }
  }
  return totals;
}

function sessionVolume(days: readonly ProgramDay[]): Finding[] {
  return days.flatMap((day, i) =>
    [...groupSets(day.prescriptions)].flatMap(([group, sets]): Finding[] =>
      sets > SESSION_GROUP_SETS
        ? [
            {
              code: "session_volume_high",
              path: `days[${i}]`,
              message: `${day.name} gives ${group} ${num(sets)} hard sets. Up to ${SESSION_GROUP_SETS} a session works best; move the rest to another day.`,
            },
          ]
        : [],
    ),
  );
}

function frequency(days: readonly ProgramDay[]): Finding[] {
  if (days.length < 2) {
    return [];
  }
  const perDay = days.map((day) => groupSets(day.prescriptions));
  const weekly = new Map<MuscleGroup, number>();
  for (const day of perDay) {
    for (const [group, sets] of day) {
      weekly.set(group, (weekly.get(group) ?? 0) + sets);
    }
  }
  return [...weekly].flatMap(([group, sets]): Finding[] => {
    const trained = perDay.filter((day) => (day.get(group) ?? 0) >= 1).length;
    const wanted = Math.max(2, Math.ceil(sets / SESSION_GROUP_SETS));
    return sets >= FREQUENCY_FROM_SETS && trained < wanted
      ? [
          {
            code: "frequency_low",
            path: "days",
            message: `${group} gets ${num(sets)} hard sets on ${plural(trained, "day")} a week. Spread them over ${wanted} days or more.`,
          },
        ]
      : [];
  });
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
  return [...sessionVolume(days), ...frequency(days), ...perSlot, ...deload(spec)];
}
