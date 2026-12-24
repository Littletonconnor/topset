import catalog from "@topset/catalog/exercises.json" with { type: "json" };
import { describe, expect, test } from "vitest";
import { cardioFamily, isCardio } from "../src/cardio.ts";
import { fixture } from "./loadFixture.ts";

const doc = fixture("cardio") as { readonly families: Readonly<Record<string, readonly string[]>> };

const byId = (a: { id: string }, b: { id: string }) => a.id.localeCompare(b.id);

describe("cardio.json", () => {
  test("every exercise is in its family, and no other", () => {
    const listed = Object.entries(doc.families).flatMap(([family, ids]) => ids.map((id) => ({ family, id })));
    const found = catalog.exercises
      .map(({ id }) => ({ family: cardioFamily(id), id }))
      .filter(({ family }) => family !== null);
    expect(found.toSorted(byId)).toEqual(listed.toSorted(byId));
  });
});

describe("cardio", () => {
  test("a class is cardio, a lift and a finisher inside a workout are not", () => {
    expect(isCardio("spin-bike")).toBe(true);
    expect(isCardio("barbell-back-squat")).toBe(false);
    expect(isCardio("burpee")).toBe(false);
  });
});
