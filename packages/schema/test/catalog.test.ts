import { describe, expect, test } from "vitest";
import catalog from "@topset/catalog/exercises.json" with { type: "json" };
import {
  CatalogExercise,
  Equipment,
  EquipmentBadge,
  ExerciseIcon,
  LoadingType,
  MovementPattern,
  Muscle,
  Tracking,
} from "../src/index.ts";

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
    expect([...schema.options].sort()).toEqual([...catalog.meta.vocab[key]].sort());
  });

  test("every catalog exercise parses", () => {
    const failures = catalog.exercises.flatMap((row) => {
      const result = CatalogExercise.safeParse(row);
      return result.success ? [] : [{ id: row.id, issues: result.error.issues }];
    });
    expect(failures).toEqual([]);
  });
});
