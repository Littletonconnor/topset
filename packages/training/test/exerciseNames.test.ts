import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";
import { isClear, NameIndex } from "../src/exerciseNameIndex.ts";
import type { NamedExercise } from "../src/exerciseNameIndex.ts";
import { equipmentGear, nameWords } from "../src/exerciseNames.ts";
import { fixture } from "./loadFixture.ts";

interface Doc {
  readonly words: readonly { name: string; expected: string[] }[];
  readonly matches: readonly { name: string; source: string; expected: { id: string | null; sure: boolean } }[];
}

const doc = fixture("exercise-names") as Doc;
const rows = (
  JSON.parse(readFileSync(new URL("../../catalog/exercises.json", import.meta.url), "utf8")) as {
    exercises: (NamedExercise & { id: string })[];
  }
).exercises;
const index = new NameIndex(rows);

describe("exercise-names.json words", () => {
  test.each(doc.words)("$name", (c) => {
    expect(nameWords(c.name)).toEqual(c.expected);
  });
});

describe("exercise-names.json matches", () => {
  test.each(doc.matches)("$source: $name", (c) => {
    const ranked = index.rank(c.name);
    expect({ id: ranked[0]?.row.id ?? null, sure: isClear(ranked) }).toEqual(c.expected);
  });
});

describe("name index", () => {
  test("a name of only equipment names no exercise", () => {
    expect(index.rank("Barbell")).toEqual([]);
  });

  test("equipment ids read as gear words", () => {
    expect(equipmentGear(["ez_bar", "bench", "rope_attachment", "smith_machine", "plate_loaded_machine"])).toEqual([
      "ez",
      "rope",
      "smith",
      "plate",
      "machine",
    ]);
  });

  test("equal scores keep the list's order", () => {
    const twins = new NameIndex([
      { id: "a", name: "Lying Leg Curl", aliases: [], equipment: ["machine"] },
      { id: "b", name: "Seated Leg Curl", aliases: [], equipment: ["machine"] },
    ]);
    const ranked = twins.rank("Leg Curl");
    expect(ranked.map((match) => match.row.id)).toEqual(["a", "b"]);
    expect(isClear(ranked)).toBe(false);
  });
});
