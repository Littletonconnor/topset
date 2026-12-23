import { describe, expect, test } from "vitest";
import catalog from "@topset/catalog/exercises.json" with { type: "json" };
import equipment from "@topset/catalog/equipment.json" with { type: "json" };
import { CatalogExercise } from "../src/exercise.ts";
import { Equipment } from "../src/equipment.ts";
import { EquipmentBadge, ExerciseIcon, LoadingType, MovementPattern, Muscle, Tracking } from "../src/vocab.ts";

const byName = (a: string, b: string): number => a.localeCompare(b);

describe("the schema matches packages/catalog", () => {
  test.each([
    ["movement_pattern", MovementPattern],
    ["muscles", Muscle],
    ["equipment", Equipment],
    ["loading_type", LoadingType],
    ["tracking", Tracking],
    ["icon", ExerciseIcon],
    ["equipment_badge", EquipmentBadge],
  ] as const)("vocabulary %s has the same values", (key, schema) => {
    expect(schema.options.toSorted(byName)).toEqual(catalog.meta.vocab[key].toSorted(byName));
  });

  test("the equipment list a gym picks from has every piece an exercise can need, once", () => {
    const listed = equipment.sections.flatMap((section) => section.items.map((item) => item.id));
    // "bodyweight" needs nothing, so nobody picks it.
    expect(listed.toSorted(byName)).toEqual(Equipment.options.filter((id) => id !== "bodyweight").toSorted(byName));
    const used = new Set(catalog.exercises.flatMap((row) => row.equipment));
    expect(listed.filter((id) => !used.has(id))).toEqual([]);
  });

  test("every catalog exercise parses", () => {
    const failures = catalog.exercises.flatMap((row) => {
      const result = CatalogExercise.safeParse(row);
      return result.success ? [] : [{ id: row.id, issues: result.error.issues }];
    });
    expect(failures).toEqual([]);
  });
});
