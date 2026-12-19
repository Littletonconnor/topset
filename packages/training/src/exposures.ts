// One lift's history as exposures: each completed session that trained it,
// with that day's best e1RM, top set, tonnage, hard sets and PRs. Built once
// per read and shared by every progress figure, so the history is walked once.
import { effectiveLoad, setE1rm } from "./e1rm.ts";
import { detectPrs, emptyBests } from "./prs.ts";
import type { PrHit, RunningBests } from "./prs.ts";
import { hardSetCredit, isSetPart, setTonnage } from "./sets.ts";
import type { ExerciseInput, SessionInput, SetInput } from "./types.ts";
import type { Catalog } from "./volume.ts";
import { weekStart } from "./weeks.ts";

/** A non-warm-up set with reps and a load the math can use (bodyweight applied). */
export interface WorkSet {
  readonly load_lb: number;
  readonly reps: number;
  readonly rpe: number | null;
}

export interface Exposure {
  readonly exercise_id: string;
  readonly local_date: string;
  readonly week_of: string;
  /** The day's best e1RM and the set it came from. null when no set qualifies. */
  readonly e1rm_lb: number | null;
  readonly e1rm_set: WorkSet | null;
  /** Heaviest work set; ties go to more reps, then the earlier set. */
  readonly top_set: WorkSet | null;
  readonly tonnage_lb: number;
  readonly hard_sets: number;
  readonly sets: readonly WorkSet[];
  /** Work sets with no RPE logged, so their e1RM assumed a set to failure. */
  readonly unrated_sets: number;
  /** Against every earlier exposure. The first exposure never has PRs. */
  readonly prs: readonly PrHit[];
}

export type LiftHistory = ReadonlyMap<string, readonly Exposure[]>;

function workSet(set: SetInput, exercise: ExerciseInput, bodyweightLb: number | null): WorkSet | null {
  if (set.type === "warmup" || isSetPart(set) || set.reps === null || set.reps <= 0) {
    return null;
  }
  const load = effectiveLoad(set, exercise, bodyweightLb);
  if ("skipped" in load) {
    return null;
  }
  return { load_lb: load.load_lb, reps: set.reps, rpe: set.rpe };
}

function isHeavier(a: WorkSet, b: WorkSet | null): boolean {
  return b === null || a.load_lb > b.load_lb || (a.load_lb === b.load_lb && a.reps > b.reps);
}

interface Measured {
  e1rm_lb: number | null;
  e1rm_set: WorkSet | null;
  top_set: WorkSet | null;
  tonnage: number;
  hard_sets: number;
  unrated_sets: number;
  sets: WorkSet[];
}

function measure(sets: readonly SetInput[], exercise: ExerciseInput, bodyweightLb: number | null): Measured {
  const m: Measured = {
    e1rm_lb: null,
    e1rm_set: null,
    top_set: null,
    tonnage: 0,
    hard_sets: 0,
    unrated_sets: 0,
    sets: [],
  };
  for (const set of sets) {
    m.hard_sets += hardSetCredit(set);
    m.tonnage += setTonnage(set, exercise, bodyweightLb);
    const work = workSet(set, exercise, bodyweightLb);
    if (work === null) {
      continue;
    }
    m.sets.push(work);
    if (work.rpe === null) {
      m.unrated_sets += 1;
    }
    if (isHeavier(work, m.top_set)) {
      m.top_set = work;
    }
    const e1rm = setE1rm(set, exercise, bodyweightLb).e1rm_lb;
    if (e1rm !== null && (m.e1rm_lb === null || e1rm > m.e1rm_lb)) {
      m.e1rm_lb = e1rm;
      m.e1rm_set = work;
    }
  }
  return m;
}

/** Each completed session's sets per exercise, merged when an exercise appears twice. */
function setsByExercise(session: SessionInput): Map<string, SetInput[]> {
  const byExercise = new Map<string, SetInput[]>();
  for (const entry of session.exercises) {
    const list = byExercise.get(entry.exercise_id);
    if (list === undefined) {
      byExercise.set(entry.exercise_id, [...entry.sets]);
    } else {
      list.push(...entry.sets);
    }
  }
  return byExercise;
}

function isCounted(session: SessionInput): boolean {
  return session.status === undefined || session.status === "completed";
}

/**
 * Every lift's exposures, oldest first, with PRs marked against all earlier
 * ones. Sessions on the same day keep their input order. Exercises missing
 * from the catalog are left out (weeklyVolume reports them).
 */
export function liftHistory(sessions: readonly SessionInput[], catalog: Catalog): LiftHistory {
  const ordered = sessions
    .filter(isCounted)
    .toSorted((a, b) => Number(a.local_date > b.local_date) - Number(a.local_date < b.local_date));
  const history = new Map<string, Exposure[]>();
  const bests = new Map<string, RunningBests>();
  for (const session of ordered) {
    const weekOf = weekStart(session.local_date);
    for (const [exerciseId, sets] of setsByExercise(session)) {
      const exercise = catalog.get(exerciseId);
      if (exercise === undefined) {
        continue;
      }
      const m = measure(sets, exercise, session.bodyweight_lb ?? null);
      const running = bests.get(exerciseId) ?? emptyBests();
      const tonnage = Math.round(m.tonnage);
      const prs = detectPrs(running, { e1rm_lb: m.e1rm_lb, top_set: m.top_set, sets: m.sets, tonnage_lb: tonnage });
      bests.set(exerciseId, running);
      const exposure: Exposure = {
        exercise_id: exerciseId,
        local_date: session.local_date,
        week_of: weekOf,
        e1rm_lb: m.e1rm_lb,
        e1rm_set: m.e1rm_set,
        top_set: m.top_set,
        tonnage_lb: tonnage,
        hard_sets: m.hard_sets,
        sets: m.sets,
        unrated_sets: m.unrated_sets,
        prs,
      };
      const list = history.get(exerciseId);
      if (list === undefined) {
        history.set(exerciseId, [exposure]);
      } else {
        list.push(exposure);
      }
    }
  }
  return history;
}

/** Exposures from `from` to `to`, inclusive local dates. */
export function within(exposures: readonly Exposure[], from: string, to: string): Exposure[] {
  return exposures.filter((e) => e.local_date >= from && e.local_date <= to);
}
