import { describe, expect, test } from "vitest";
import catalog from "@topset/catalog/exercises.json" with { type: "json" };
import file from "@topset/catalog/programs.json" with { type: "json" };
import { ReadyPrograms } from "../src/readyProgram.ts";

const { programs, lifts } = ReadyPrograms.parse(file);
const inCatalog = new Set(catalog.exercises.map((row) => row.id));
const days = programs.flatMap((program) =>
  program.versions.flatMap((version) => version.days.map((day) => ({ program, version, day }))),
);

describe("ready-made programs", () => {
  test("every lift and every swap is in the catalog and says why it is there", () => {
    const used = [
      ...days.flatMap(({ day }) => day.lifts.map((lift) => lift.exercise)),
      ...Object.values(lifts).flatMap((lift) => lift.swaps),
    ];
    expect(used.filter((id) => !inCatalog.has(id) || !Object.hasOwn(lifts, id))).toEqual([]);
    expect(Object.keys(lifts).filter((id) => !used.includes(id))).toEqual([]);
  });

  test("every picture is in the catalog, and set weekdays match the workouts", () => {
    expect(programs.filter((program) => !inCatalog.has(program.picture)).map((program) => program.id)).toEqual([]);
    for (const { weekdays, versions } of programs) {
      expect(versions.every((version) => weekdays === undefined || version.days.length === weekdays.length)).toBe(true);
    }
  });

  test("a program is written once for each number of days, fewest first", () => {
    for (const { versions } of programs) {
      const counts = versions.map((version) => version.days.length);
      expect(counts).toEqual([...new Set(counts)].toSorted((a, b) => a - b));
    }
  });

  test("a day has each lift once, and a week has each day name once", () => {
    for (const { version, day } of days) {
      expect(new Set(day.lifts.map((lift) => lift.exercise)).size).toBe(day.lifts.length);
      expect(new Set(version.days.map((other) => other.name)).size).toBe(version.days.length);
    }
  });

  test("the words follow the app's voice", () => {
    const later = programs.flatMap((program) => program.versions).flatMap((version) => version.later ?? []);
    const reasons = [...programs.flatMap((program) => program.reasons), ...later];
    const words = [
      ...Object.values(lifts).map((lift) => lift.why),
      ...programs.map((program) => program.summary),
      ...reasons.flatMap((reason) => [reason.title, reason.text]),
    ];
    expect(words.filter((text) => /!|\b(?:we|our|often|usually|session)\b|—|'/i.test(text))).toEqual([]);
  });
});
