// The jobs that between them cover every muscle: a hamstring bends the knee
// and extends the hip, and one lift rarely does both. A program that leaves a
// job out trains a muscle less than its sets say. Listed most useful first,
// which is the order gaps are offered in. Worked in the same order in Swift.
import { GROUP_OF, isMuscle } from "./muscles.ts";
import type { MuscleGroup } from "./muscles.ts";

export const MUSCLE_JOBS = [
  "leg_curl",
  "hinge",
  "knee_extension",
  "vertical_pull",
  "row",
  "upper_chest",
  "side_delts",
  "triceps_overhead",
  "biceps",
  "rear_delts",
  "calves",
  "abs",
] as const;
export type MuscleJob = (typeof MUSCLE_JOBS)[number];

/** The group whose sets a lift for the job counts toward. */
export const JOB_GROUP: Readonly<Record<MuscleJob, MuscleGroup>> = {
  leg_curl: "hamstrings",
  hinge: "hamstrings",
  knee_extension: "quads",
  vertical_pull: "back",
  row: "back",
  upper_chest: "chest",
  side_delts: "shoulders",
  triceps_overhead: "arms",
  biceps: "arms",
  rear_delts: "shoulders",
  calves: "calves",
  abs: "core",
};

export interface JobExercise {
  readonly id: string;
  readonly movement_pattern: string;
  readonly primary_muscles: readonly string[];
}

const LEGS: ReadonlySet<MuscleGroup> = new Set(["quads", "hamstrings", "glutes", "calves"]);
/**
 * Triceps lifts with the arm raised or angled back past the body, which stretch the long
 * head. A lift the lifter made (cx_) doesn't say, so it counts rather than be called missing. */
const ARM_RAISED = /^cx_|overhead|skull-crusher|pjr-pullover|incline-cable-triceps/;

/** Jobs a movement pattern does whatever its muscles. */
const BY_PATTERN: Readonly<Partial<Record<string, MuscleJob>>> = {
  knee_flexion: "leg_curl",
  hinge: "hinge",
  knee_extension: "knee_extension",
  vertical_pull: "vertical_pull",
  horizontal_pull: "row",
  elbow_flexion: "biceps",
  calf_raise: "calves",
};

/** Jobs that training the muscle first does, whatever the movement. */
const BY_MUSCLE = ["upper_chest", "side_delts", "rear_delts"] as const;

/** The jobs one exercise does. */
export function jobsOf(exercise: JobExercise): ReadonlySet<MuscleJob> {
  const { id, movement_pattern: pattern, primary_muscles: muscles } = exercise;
  const byPattern = BY_PATTERN[pattern];
  const jobs = new Set<MuscleJob>(byPattern === undefined ? [] : [byPattern]);
  if (pattern === "elbow_extension" && ARM_RAISED.test(id)) {
    jobs.add("triceps_overhead");
  }
  if (pattern.startsWith("core_") && muscles.some((m) => m === "abs" || m === "obliques")) {
    jobs.add("abs");
  }
  // Rotator cuff work is too light to grow the rear delts.
  const heavy = pattern !== "shoulder_rotation";
  for (const muscle of BY_MUSCLE.filter((m) => heavy && muscles.includes(m))) {
    jobs.add(muscle);
  }
  return jobs;
}

/**
 * The jobs none of these lifts does. A half of the body with no lifts at all
 * was left out on purpose, so its jobs are not gaps.
 */
export function jobGaps(exercises: readonly JobExercise[]): MuscleJob[] {
  const done = new Set(exercises.flatMap((e) => [...jobsOf(e)]));
  const groups = exercises.flatMap((e) => e.primary_muscles.flatMap((m) => (isMuscle(m) ? [GROUP_OF[m]] : [])));
  const legs = groups.some((g) => g !== null && LEGS.has(g));
  const upper = groups.some((g) => g !== null && g !== "core" && !LEGS.has(g));
  return MUSCLE_JOBS.filter((job) => !done.has(job) && (LEGS.has(JOB_GROUP[job]) ? legs : upper));
}
