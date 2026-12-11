// What a week of a program adds up to: sessions, sets, minutes per day, and
// hard sets per muscle group against the typical weekly band. validate_program
// reports these, and so does the review card.
import type { Prescription, ProgramDay } from "@topset/schema/program.ts";
import type { MuscleGroup } from "@topset/schema/vocab.ts";
import { MUSCLE_GROUPS, muscleCredits } from "@topset/training/muscles.ts";
import { bandStatus, formatRange, GROUP_TARGETS } from "@topset/training/periodVolume.ts";
import { exerciseById } from "./catalog.ts";
import type { Finding } from "./programNormalize.ts";

/** Seconds under the bar per working set, when the target isn't a time. */
const WORK_S = 40;
/** Ramp-up sets before a loaded compound lift with automatic warm-ups. */
const WARMUP_S = 180;

export interface RestDefaults {
  readonly compound_s: number;
  readonly accessory_s: number;
}

export interface ProgramStats {
  readonly sessions_per_week: number;
  readonly sets_per_week: number;
  readonly minutes: { day: string; min: number }[];
  readonly hard_sets_by_group: {
    group: MuscleGroup;
    sets: number;
    target: string;
    status: "low" | "low_edge" | "ok" | "high_edge" | "high";
  }[];
}

function prescriptionSeconds(item: Prescription, rest: RestDefaults): number {
  const exercise = exerciseById(item.exercise_id);
  const compound = exercise?.mechanic === "compound";
  const restS = item.rest_s ?? (compound ? rest.compound_s : rest.accessory_s);
  const workS = item.target.kind === "time" ? item.target.seconds : WORK_S;
  const warmups = compound && item.warmups === "auto" && item.target.kind !== "time" ? WARMUP_S : 0;
  // No rest after the last set.
  return item.sets * workS + (item.sets - 1) * restS + warmups;
}

/** Minutes for one day, rounded up to the minute. */
export function dayMinutes(day: ProgramDay, rest: RestDefaults): number {
  const seconds = day.prescriptions.reduce((sum, item) => sum + prescriptionSeconds(item, rest), 0);
  return Math.ceil(seconds / 60);
}

/** Planned hard sets per group in one week: each working set credits its muscles, primary 1 and secondary 0.5. */
function weeklyGroupSets(days: readonly ProgramDay[]): Map<MuscleGroup, number> {
  const totals = new Map<MuscleGroup, number>();
  for (const item of days.flatMap((day) => day.prescriptions)) {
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

export function programStats(days: readonly ProgramDay[], rest: RestDefaults): ProgramStats {
  const groups = weeklyGroupSets(days);
  const hardSets = MUSCLE_GROUPS.map((group) => {
    const sets = groups.get(group) ?? 0;
    const range = GROUP_TARGETS[group];
    return { group, sets, target: formatRange(range), status: bandStatus(sets, range) };
  });
  return {
    sessions_per_week: days.length,
    sets_per_week: days.reduce((sum, day) => sum + day.prescriptions.reduce((n, item) => n + item.sets, 0), 0),
    minutes: days.map((day) => ({ day: day.name, min: dayMinutes(day, rest) })),
    hard_sets_by_group: hardSets,
  };
}

const VOLUME_WORDS: Record<
  ProgramStats["hard_sets_by_group"][number]["status"],
  { code: string; where: string } | null
> = {
  low: { code: "volume_low", where: "under" },
  low_edge: { code: "volume_low", where: "at the bottom of" },
  ok: null,
  high_edge: { code: "volume_high", where: "at the top of" },
  high: { code: "volume_high", where: "over" },
};

/** Groups under or over their band, and days longer than the lifter's session. */
export function statsWarnings(stats: ProgramStats, sessionMinutes: number): Finding[] {
  const volume = stats.hard_sets_by_group.flatMap((row): Finding[] => {
    const words = VOLUME_WORDS[row.status];
    if (words === null) {
      return [];
    }
    const message = `${capitalize(row.group)} ${row.sets} hard sets a week, ${words.where} ${row.target}.`;
    return [{ code: words.code, path: "days", message }];
  });
  const long = stats.minutes.flatMap((day, i): Finding[] =>
    day.min > sessionMinutes
      ? [
          {
            code: "day_too_long",
            path: `days[${i}]`,
            message: `${day.day} runs about ${day.min} min (you have ${sessionMinutes}).`,
          },
        ]
      : [],
  );
  return [...volume, ...long];
}

const capitalize = (text: string): string => `${text.charAt(0).toUpperCase()}${text.slice(1)}`;
