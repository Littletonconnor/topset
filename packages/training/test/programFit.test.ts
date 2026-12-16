import { describe, expect, test } from "vitest";
import type { FitExercise, FitInput, FitResult } from "../src/fitTypes.ts";
import { programFit } from "../src/programFit.ts";
import { fixture } from "./loadFixture.ts";

type Lift = Omit<FitExercise, "id" | "sets">;
interface Case {
  readonly name: string;
  readonly input: Omit<FitInput, "days"> & {
    readonly days: readonly (Omit<FitInput["days"][number], "exercises"> & {
      readonly exercises: readonly { readonly id: string; readonly sets: number }[];
    })[];
  };
  readonly expected: FitResult;
}

const doc = fixture("fit") as { exercises: Record<string, Lift>; cases: readonly Case[] };

function resolve(input: Case["input"]): FitInput {
  const days = input.days.map((day) => ({
    ...day,
    exercises: day.exercises.map((item) => {
      const lift = doc.exercises[item.id];
      if (lift === undefined) {
        throw new Error(`fit.json has no exercise ${item.id}`);
      }
      return { ...lift, id: item.id, sets: item.sets };
    }),
  }));
  return { ...input, days };
}

describe("fit.json", () => {
  test.each(doc.cases)("$name", (c) => {
    expect(programFit(resolve(c.input))).toEqual(c.expected);
  });
});
