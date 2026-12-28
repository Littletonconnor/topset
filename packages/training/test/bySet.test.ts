import { describe, expect, test } from "vitest";
import { heaviestSet, resizedSets, setLoads, shiftedSets } from "../src/bySet.ts";
import type { SetDose } from "../src/bySet.ts";
import { DEFAULT_GYM } from "../src/types.ts";
import type { LoadingType } from "../src/types.ts";
import { fixture } from "./loadFixture.ts";

interface Case<Expected> {
  readonly name: string;
  readonly sets: readonly SetDose[];
  readonly expected: Expected;
}

const doc = fixture("by-set") as {
  readonly heaviest: readonly Case<SetDose>[];
  readonly resized: readonly (Case<SetDose[]> & { readonly count: number })[];
  readonly shifted: readonly (Case<SetDose[]> & { readonly points: number; readonly more_reps: number })[];
  readonly loads: readonly (Case<number[]> & {
    readonly top_lb: number;
    readonly max_lb: number | null;
    readonly loading_type: LoadingType;
  })[];
};

describe("by-set.json", () => {
  test.each(doc.heaviest)("heaviest: $name", (c) => {
    expect(heaviestSet(c.sets)).toEqual(c.expected);
  });
  test.each(doc.resized)("resized: $name", (c) => {
    expect(resizedSets(c.sets, c.count)).toEqual(c.expected);
  });
  test.each(doc.shifted)("shifted: $name", (c) => {
    expect(shiftedSets(c.sets, c.points, c.more_reps)).toEqual(c.expected);
  });
  test.each(doc.loads)("loads: $name", (c) => {
    expect(setLoads(c.sets, { ...c, gym: DEFAULT_GYM })).toEqual(c.expected);
  });
});

test("no sets have no heaviest one", () => {
  expect(heaviestSet([])).toBeNull();
  expect(resizedSets([], 3)).toEqual([]);
});
