// Each set in the fields its exercise is measured by. A timed set from an app
// build that kept seconds in `reps` is read and stored with them in
// `duration_s`; a set still missing its measure is stored as sent and counted,
// never refused, because the phone's database is the record.
import type { LoggedSet, Session } from "@topset/schema/log.ts";
import type { Tracking } from "@topset/schema/vocab.ts";
import { measuredSetText } from "@topset/training/measures.ts";
import { isMeasured } from "@topset/training/progression/measured.ts";
import { displayUnit, fromPounds } from "@topset/training/units.ts";
import { exerciseById } from "./catalog.ts";
import { num, setsLine } from "./display.ts";

/** The fields a set of each kind must carry once logged. */
const MEASURES: Record<Tracking, readonly ("load_lb" | "reps" | "duration_s" | "distance_m")[]> = {
  weight_reps: ["load_lb", "reps"],
  reps: ["reps"],
  assisted_reps: ["reps"],
  time: ["duration_s"],
  weight_time: ["duration_s"],
  weight_distance: ["distance_m"],
  distance_time: [],
};

/** The fields of a set this file reads. */
type Measured = Pick<LoggedSet, "type" | "load_lb" | "reps" | "duration_s" | "distance_m">;

/** A set of a timed exercise with seconds in `reps` moves them to `duration_s`. */
export function measuredSet<S extends Measured>(set: S, tracking: Tracking | null): S {
  const timed = tracking === "time" || tracking === "weight_time";
  if (!timed || set.duration_s !== null || set.reps === null) {
    return set;
  }
  return { ...set, duration_s: set.reps > 0 ? set.reps : null, reps: null };
}

/** True for a set held or worked for a time, with no reps counted. */
const isTimed = (set: Measured): boolean => set.duration_s !== null && set.reps === null;

/** True when a logged set lacks a field its kind needs. Cardio needs distance or time. */
export function missesMeasure(set: Measured, tracking: Tracking): boolean {
  if (tracking === "distance_time") {
    return set.distance_m === null && set.duration_s === null;
  }
  // A lift counted in reps may be done for time instead, as a HIIT workout's squats are.
  if (isTimed(set)) {
    return false;
  }
  return MEASURES[tracking].some((field) => set[field] === null);
}

/** Missing measures in one session, by tracking, for error reporting. */
export interface MeasureGaps {
  readonly count: number;
  readonly trackings: readonly Tracking[];
}

/** One exercise in a session, as far as this file reads it. */
interface Entry<S extends Measured> {
  readonly exercise_id: string;
  readonly sets: readonly S[];
}

/** The exercises with every set in its exercise's fields, and the sets that still lack one. */
export function measuredExercises<S extends Measured, E extends Entry<S>>(
  entries: readonly E[],
): { exercises: E[]; gaps: MeasureGaps } {
  let count = 0;
  const trackings = new Set<Tracking>();
  const exercises = entries.map((entry) => {
    const tracking = exerciseById(entry.exercise_id)?.tracking ?? null;
    const sets = entry.sets.map((set) => {
      const shaped = measuredSet(set, tracking);
      if (tracking !== null && shaped.type !== "warmup" && missesMeasure(shaped, tracking)) {
        count += 1;
        trackings.add(tracking);
      }
      return shaped;
    });
    return { ...entry, sets };
  });
  return { exercises, gaps: { count, trackings: [...trackings].toSorted() } };
}

/** The session with every set in its exercise's fields, and the sets that still lack one. */
export function measuredSession(session: Session): { session: Session; gaps: MeasureGaps } {
  const { exercises, gaps } = measuredExercises(session.exercises);
  return { session: { ...session, exercises }, gaps };
}

/** A load as a set reads it, in the lifter's unit without the unit: "70". */
function bareLoad(pounds: number): string {
  return num(fromPounds(pounds, displayUnit()));
}

/** Working sets in one line: "0:45, 0:45, 0:40" or "70 × 40 yd, …" for measured exercises, else house notation. */
export function exerciseSetsLine(exerciseId: string, sets: readonly (Measured & Pick<LoggedSet, "rpe">)[]): string {
  const exercise = exerciseById(exerciseId);
  const tracking = exercise?.tracking ?? null;
  const scale = exercise?.distance_unit ?? "short";
  if (tracking === null || !isMeasured(tracking)) {
    if (!sets.some(isTimed)) {
      return setsLine(sets);
    }
    const timed = { tracking: "weight_time", scale, loadText: bareLoad } as const;
    return sets.map((set) => (isTimed(set) ? measuredSetText(set, timed) : setsLine([set]))).join(", ");
  }
  const words = { tracking, scale, loadText: bareLoad } as const;
  const lines = sets.flatMap((set) => {
    const text = measuredSetText(measuredSet(set, tracking), words);
    return text === null ? [] : [text];
  });
  return lines.length === 0 ? "No working sets" : lines.join(", ");
}
