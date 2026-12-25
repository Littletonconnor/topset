import { describe, expect, test } from "vitest";
import catalog from "@topset/catalog/exercises.json" with { type: "json" };
import file from "@topset/catalog/programs.json" with { type: "json" };
import { jobGaps, jobsOf } from "../src/muscleJobs.ts";
import type { JobExercise, MuscleJob } from "../src/muscleJobs.ts";
import { fixture } from "./loadFixture.ts";

const { jobs, gaps } = fixture("muscle-jobs") as {
  readonly jobs: readonly (JobExercise & { readonly jobs: readonly MuscleJob[] })[];
  readonly gaps: readonly {
    readonly name: string;
    readonly ids: readonly string[];
    readonly expected: readonly MuscleJob[];
  }[];
};

describe("muscle-jobs.json", () => {
  test.each(jobs)("$id", (row) => {
    expect([...jobsOf(row)]).toEqual(row.jobs);
  });
  test.each(gaps)("$name", (c) => {
    expect(jobGaps(jobs.filter((row) => c.ids.includes(row.id)))).toEqual(c.expected);
  });
});

/** What a version leaves out on purpose: two days hold the big lifts, a first
 * program holds ones to learn, and a home may have nothing to hang from. */
const LEFT_OUT: Readonly<Record<string, readonly MuscleJob[]>> = {
  "first-full-body 2": ["knee_extension", "triceps_overhead", "rear_delts", "abs"],
  "first-full-body 3": ["triceps_overhead", "rear_delts", "abs"],
  "first-full-body 4": ["triceps_overhead", "rear_delts", "abs"],
  "glutes-and-legs-first 2": ["knee_extension", "rear_delts", "abs"],
  "bigger-upper-body 2": ["rear_delts", "abs"],
  "dumbbells-and-a-bench 3": ["vertical_pull"],
  "dumbbells-and-a-bench 4": ["vertical_pull"],
  "barbell-and-a-rack 3": ["vertical_pull"],
  "barbell-and-a-rack 4": ["vertical_pull"],
  "just-kettlebells 3": ["vertical_pull", "upper_chest"],
  "just-bands 3": ["upper_chest"],
};

describe("ready-made muscle programs", () => {
  const rows = new Map(catalog.exercises.map((row) => [row.id, row]));
  const versions = file.programs
    .filter((program) => program.goal === "muscle")
    .flatMap((program) =>
      program.versions.map((version) => ({ name: `${program.id} ${version.days.length}`, version })),
    );

  test.each(versions)("$name does every job, or says what waits", ({ name, version }) => {
    const lifts = version.days.flatMap((day) => day.lifts).flatMap((lift) => rows.get(lift.exercise) ?? []);
    expect(jobGaps(lifts)).toEqual(LEFT_OUT[name] ?? []);
    expect("later" in version).toBe(name in LEFT_OUT);
  });
});
