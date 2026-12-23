import { describe, expect, test } from "vitest";
import catalog from "@topset/catalog/exercises.json" with { type: "json" };
import file from "@topset/catalog/guides.json" with { type: "json" };
import { LiftGuides } from "../src/liftGuide.ts";

const { sources, guides, lifts } = LiftGuides.parse(file);
const byName = (a: string, b: string): number => a.localeCompare(b);
const lines = Object.entries(guides).flatMap(([key, guide]) =>
  [...guide.cues, ...guide.tips].map((line) => ({ key, line })),
);
const text = lines.flatMap(({ key, line }) =>
  ("why" in line ? [line.cue, line.why] : [line.tip]).map((words) => ({ key, words })),
);

describe("lift guides", () => {
  test("every catalog exercise has one, and nothing else does", () => {
    expect(Object.keys(lifts).toSorted(byName)).toEqual(catalog.exercises.map((row) => row.id).toSorted(byName));
  });

  test("every guide is used and every lift's guide exists", () => {
    expect([...new Set(Object.values(lifts))].toSorted(byName)).toEqual(Object.keys(guides).toSorted(byName));
  });

  test("every cue and tip names a source, and every source is used", () => {
    expect([...new Set(lines.map(({ line }) => line.source))].toSorted(byName)).toEqual(
      Object.keys(sources).toSorted(byName),
    );
  });

  test("an explanation is at most three short sentences", () => {
    const long = text.filter(({ words }) => words.split(/[.?](?:\s|$)/).filter(Boolean).length > 3);
    expect(long).toEqual([]);
  });

  test("the words name no coach", () => {
    const surnames = Object.values(sources).map(({ coach }) => coach.split(" ").at(-1) ?? coach);
    const named = text.filter(({ words }) => surnames.some((name) => name !== "Low" && words.includes(name)));
    expect(named).toEqual([]);
  });

  test("the words follow the app's voice", () => {
    expect(text.filter(({ words }) => /!|\b(?:we|our|often|usually|session)\b|—|'/i.test(words))).toEqual([]);
  });
});
