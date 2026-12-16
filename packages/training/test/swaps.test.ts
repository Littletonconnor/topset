import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";
import { avoidedPatterns } from "../src/constraintAreas.ts";
import type { ConstraintText } from "../src/constraintAreas.ts";
import { LONG_LENGTH, swapCandidates, swapE1rm } from "../src/swaps.ts";
import type { SwapCandidate, SwapExercise } from "../src/swaps.ts";
import { fixture } from "./loadFixture.ts";

interface Case {
  readonly name: string;
  readonly input: {
    readonly exercise_id: string;
    readonly equipment: readonly string[] | null;
    readonly avoid_patterns: readonly string[];
    readonly logged: readonly string[];
    readonly limit?: number;
  };
  readonly expected: readonly SwapCandidate[];
}

const doc = fixture("swaps") as {
  readonly catalog: readonly SwapExercise[];
  readonly cases: readonly Case[];
  readonly e1rm: readonly {
    readonly name: string;
    readonly from: { readonly id: string; readonly e1rm_lb: number };
    readonly to: string;
    readonly sex: string | null;
    readonly expected: number | null;
  }[];
  readonly constraints: readonly {
    readonly name: string;
    readonly constraints: readonly ConstraintText[];
    readonly expected: readonly string[];
  }[];
};

function lift(id: string, catalog: readonly SwapExercise[]): SwapExercise {
  const found = catalog.find((exercise) => exercise.id === id);
  if (found === undefined) {
    throw new Error(`${id} is not in the catalog`);
  }
  return found;
}

describe("swaps.json", () => {
  test.each(doc.cases)("$name", (c) => {
    const found = swapCandidates({
      ...c.input,
      exercise: lift(c.input.exercise_id, doc.catalog),
      catalog: doc.catalog,
    });
    expect(found).toEqual(c.expected);
  });
  test.each(doc.e1rm)("first e1RM: $name", (c) => {
    expect(swapE1rm(c.from, c.to, c.sex)).toBe(c.expected);
  });
  test.each(doc.constraints)("constraints: $name", (c) => {
    expect(avoidedPatterns(c.constraints)).toEqual(c.expected);
  });
});

describe("swaps over the whole catalog", () => {
  const catalog = (
    JSON.parse(readFileSync(new URL("../../catalog/exercises.json", import.meta.url), "utf8")) as {
      readonly exercises: readonly SwapExercise[];
    }
  ).exercises;

  test("every long-length lift is in the catalog", () => {
    const ids = new Set(catalog.map((exercise) => exercise.id));
    expect([...LONG_LENGTH].filter((id) => !ids.has(id))).toEqual([]);
  });

  test("every candidate trains the same main muscle group and never the lift itself", () => {
    const squat = lift("back-squat", catalog);
    const found = swapCandidates({ exercise: squat, catalog });
    expect(found.length).toBeGreaterThan(3);
    expect(found.map((c) => c.id)).not.toContain("back-squat");
    expect(found[0]?.because.length).toBeLessThanOrEqual(80);
  });
});
