import { describe, expect, test } from "vitest";
import { GROUP_OF, MUSCLES, muscleCredits } from "../src/muscles.ts";
import type { ExerciseInput } from "../src/types.ts";
import { exerciseVolume, indexCatalog, weeklyVolume } from "../src/volume.ts";
import { weekStart } from "../src/weeks.ts";
import { readFileSync } from "node:fs";

const catalogDoc = JSON.parse(readFileSync(new URL("../../catalog/exercises.json", import.meta.url), "utf8")) as {
  meta: { vocab: { muscles: string[] } };
  exercises: ExerciseInput[];
};
const catalog = indexCatalog(catalogDoc.exercises);

describe("the catalog", () => {
  test("has exactly the 25 muscles the math knows", () => {
    expect(catalogDoc.meta.vocab.muscles.toSorted()).toEqual(MUSCLES.toSorted());
    expect(Object.keys(GROUP_OF).toSorted()).toEqual(MUSCLES.toSorted());
  });

  test("every exercise credits at least one muscle, and every primary is a full set", () => {
    for (const exercise of catalogDoc.exercises) {
      const credits = muscleCredits(exercise);
      expect(credits.muscles.length, exercise.id).toBeGreaterThan(0);
      for (const muscle of exercise.primary_muscles) {
        expect(credits.muscles.find(([m]) => m === muscle)?.[1], exercise.id).toBe(1);
      }
    }
  });

  test("a group never gets more than one set per set", () => {
    for (const exercise of catalogDoc.exercises) {
      for (const [, credit] of muscleCredits(exercise).groups) {
        expect(credit).toBeLessThanOrEqual(1);
      }
    }
  });
});

describe("weekStart", () => {
  test.each([
    ["2026-11-30", "2026-11-30"],
    ["2026-12-02", "2026-11-30"],
    ["2026-12-06", "2026-11-30"],
    ["2026-12-07", "2026-12-07"],
    ["2027-01-01", "2026-12-28"],
    ["2024-03-01", "2024-02-26"],
    ["1970-01-01", "1969-12-29"],
  ])("%s → %s", (date, monday) => {
    expect(weekStart(date)).toBe(monday);
  });

  test("rejects anything but YYYY-MM-DD", () => {
    expect(() => weekStart("12/02/2026")).toThrow(RangeError);
  });
});

describe("exerciseVolume", () => {
  const bench = catalog.get("barbell-bench-press");
  test("sums one exercise in one session", () => {
    if (bench === undefined) {
      throw new Error("catalog is missing bench press");
    }
    const result = exerciseVolume(
      {
        exercise_id: "barbell-bench-press",
        sets: [
          { type: "warmup", load_lb: 135, reps: 5, rpe: null },
          { type: "working", load_lb: 185, reps: 8, rpe: 8 },
          { type: "working", load_lb: 185, reps: 8, rpe: 8.5 },
          { type: "working", load_lb: 185, reps: 7, rpe: 9 },
          { type: "drop", load_lb: 135, reps: 10, rpe: 6 },
        ],
      },
      bench,
    );
    expect(result).toEqual({
      exercise_id: "barbell-bench-press",
      hard_sets: 3,
      working_sets: 4,
      tonnage_lb: 185 * 23 + 1350,
      top_set: { load_lb: 185, reps: 8 },
      e1rm_lb: 247,
    });
  });

  test("a unilateral set logged once counts both sides of tonnage", () => {
    const split = catalog.get("bulgarian-split-squat");
    if (split === undefined) {
      throw new Error("catalog is missing split squat");
    }
    const result = exerciseVolume(
      { exercise_id: split.id, sets: [{ type: "working", load_lb: 40, reps: 10, rpe: 8 }] },
      split,
    );
    expect(result.tonnage_lb).toBe(800);
    expect(result.hard_sets).toBe(1);
  });
});

describe("weeklyVolume", () => {
  test("in-progress sessions wait until they are finished", () => {
    const weeks = weeklyVolume(
      [
        {
          local_date: "2026-12-02",
          status: "in_progress",
          exercises: [
            { exercise_id: "barbell-bench-press", sets: [{ type: "working", load_lb: 185, reps: 8, rpe: 8 }] },
          ],
        },
      ],
      catalog,
    );
    expect(weeks).toEqual([]);
  });
});
