import { isCardio } from "./cardio.ts";
import { bestE1rm } from "./e1rm.ts";
import { muscleCredits } from "./muscles.ts";
import type { Muscle, MuscleGroup } from "./muscles.ts";
import { hardSetCredit, setTonnage, topSet } from "./sets.ts";
import type { ExerciseInput, SessionExerciseInput, SessionInput } from "./types.ts";
import { weekStart } from "./weeks.ts";

export type Catalog = ReadonlyMap<string, ExerciseInput>;

export function indexCatalog(exercises: readonly ExerciseInput[]): Catalog {
  return new Map(exercises.map((exercise) => [exercise.id, exercise]));
}

export interface ExerciseVolume {
  readonly exercise_id: string;
  readonly hard_sets: number;
  readonly working_sets: number;
  readonly tonnage_lb: number;
  readonly top_set: { readonly load_lb: number; readonly reps: number } | null;
  readonly e1rm_lb: number | null;
}

/** Volume for one exercise in one session. */
export function exerciseVolume(
  entry: SessionExerciseInput,
  exercise: ExerciseInput,
  bodyweightLb: number | null = null,
): ExerciseVolume {
  let hardSets = 0;
  let workingSets = 0;
  let tonnage = 0;
  for (const set of entry.sets) {
    hardSets += hardSetCredit(set);
    if (set.type !== "warmup") {
      workingSets += 1;
    }
    tonnage += setTonnage(set, exercise, bodyweightLb);
  }
  const top = topSet(entry.sets, exercise, bodyweightLb);
  return {
    exercise_id: entry.exercise_id,
    hard_sets: hardSets,
    working_sets: workingSets,
    tonnage_lb: Math.round(tonnage),
    top_set: top === null ? null : { load_lb: top.load_lb, reps: top.reps },
    e1rm_lb: bestE1rm(entry.sets, exercise, bodyweightLb)?.e1rm_lb ?? null,
  };
}

export interface WeekVolume {
  /** Monday of the calendar week. */
  readonly week_of: string;
  readonly sessions: number;
  readonly by_muscle: Partial<Record<Muscle, number>>;
  readonly by_group: Partial<Record<MuscleGroup, number>>;
  readonly by_exercise: Readonly<Record<string, { hard_sets: number; tonnage_lb: number }>>;
  readonly tonnage_lb: number;
  /** Logged exercise ids missing from the catalog, so a caller can surface them. */
  readonly unknown_exercises: readonly string[];
}

interface MutableWeek {
  week_of: string;
  sessions: number;
  by_muscle: Partial<Record<Muscle, number>>;
  by_group: Partial<Record<MuscleGroup, number>>;
  by_exercise: Record<string, { hard_sets: number; tonnage_lb: number }>;
  tonnage_lb: number;
  unknown_exercises: string[];
}

function emptyWeek(weekOf: string): MutableWeek {
  return {
    week_of: weekOf,
    sessions: 0,
    by_muscle: {},
    by_group: {},
    by_exercise: {},
    tonnage_lb: 0,
    unknown_exercises: [],
  };
}

interface Logged {
  readonly entry: SessionExerciseInput;
  readonly exercise: ExerciseInput;
  readonly bw: number | null;
}

function addEntry(week: MutableWeek, { entry, exercise, bw }: Logged): void {
  const credits = muscleCredits(exercise);
  const lifting = !isCardio(entry.exercise_id);
  let hardSets = 0;
  let tonnage = 0;
  for (const set of entry.sets) {
    hardSets += lifting ? hardSetCredit(set) : 0;
    tonnage += setTonnage(set, exercise, bw);
  }
  if (hardSets > 0) {
    for (const [muscle, credit] of credits.muscles) {
      week.by_muscle[muscle] = (week.by_muscle[muscle] ?? 0) + hardSets * credit;
    }
    for (const [group, credit] of credits.groups) {
      week.by_group[group] = (week.by_group[group] ?? 0) + hardSets * credit;
    }
  }
  const row = week.by_exercise[entry.exercise_id] ?? { hard_sets: 0, tonnage_lb: 0 };
  week.by_exercise[entry.exercise_id] = row;
  row.hard_sets += hardSets;
  row.tonnage_lb += Math.round(tonnage);
  week.tonnage_lb += Math.round(tonnage);
}

function noteUnknown(week: MutableWeek, exerciseId: string): void {
  if (!week.unknown_exercises.includes(exerciseId)) {
    week.unknown_exercises.push(exerciseId);
  }
}

/**
 * Hard sets per muscle, per group and per exercise for each calendar week
 * (Monday start). Cardio adds none. Discarded and in-progress sessions are left out.
 * Returned oldest week first.
 */
export function weeklyVolume(sessions: readonly SessionInput[], catalog: Catalog): WeekVolume[] {
  const weeks = new Map<string, MutableWeek>();
  for (const session of sessions) {
    if (session.status !== undefined && session.status !== "completed") {
      continue;
    }
    const weekOf = weekStart(session.local_date);
    let week = weeks.get(weekOf);
    if (week === undefined) {
      week = emptyWeek(weekOf);
      weeks.set(weekOf, week);
    }
    week.sessions += 1;
    for (const entry of session.exercises) {
      const exercise = catalog.get(entry.exercise_id);
      if (exercise === undefined) {
        noteUnknown(week, entry.exercise_id);
      } else {
        addEntry(week, { entry, exercise, bw: session.bodyweight_lb ?? null });
      }
    }
  }
  return [...weeks.values()].toSorted((a, b) => (a.week_of < b.week_of ? -1 : 1));
}
