import { describe, expect, it } from "vitest";
import { searchCatalog, searchRows, suggestExercises } from "../src/services/catalog.ts";
import type { Searchable } from "../src/services/catalog.ts";

const first = (query: string) => searchCatalog({ query })[0]?.id;

describe("catalog search", () => {
  it("finds a lift by another app's name for it", () => {
    expect(first("EZ bar skull crushers")).toBe("ez-bar-skull-crusher");
    expect(first("Skullcrusher (EZ Bar)")).toBe("ez-bar-skull-crusher");
    expect(first("rope overhead extensions")).toBe("overhead-cable-triceps-extension");
    expect(first("Overhead Triceps Extension (Rope)")).toBe("overhead-cable-triceps-extension");
    expect(first("Triceps Pushdown (Rope)")).toBe("triceps-rope-pushdown");
    expect(first("Lat Pulldown - Underhand (Cable)")).toBe("reverse-grip-lat-pulldown");
    expect(first("Pin-Loaded Machine Chest Press")).toBe("machine-chest-press");
  });

  it("puts the variant with the named equipment first", () => {
    expect(first("Skullcrusher (Dumbbell)")).toBe("dumbbell-skull-crusher");
    expect(first("Reverse Curl (Barbell)")).toBe("reverse-curl");
    expect(first("Standing Calf Raise (Dumbbell)")).toBe("dumbbell-calf-raise");
  });

  it("still finds names and aliases word by word", () => {
    expect(first("ohp")).toBe("overhead-press");
    expect(first("rdl")).toBe("romanian-deadlift");
    expect(searchCatalog({ query: "incline press" }).length).toBeGreaterThan(3);
  });

  it("finds nothing for words that name no lift", () => {
    expect(searchCatalog({ query: "the" })).toEqual([]);
    expect(searchCatalog({ query: "xylophone" })).toEqual([]);
  });

  it("reads the lifter's own exercises the same way", () => {
    const own: Searchable[] = [
      {
        name: "Cable Rope Skull Crusher",
        aliases: [],
        movement_pattern: "elbow_extension",
        equipment: ["cable", "rope_attachment"],
        primary_muscles: ["triceps"],
        secondary_muscles: [],
      },
    ];
    expect(searchRows(own, { query: "Skullcrusher (Rope)" })).toHaveLength(1);
  });

  it("suggests lifts for an id written from another app's name", () => {
    expect(suggestExercises("ez-bar-skullcrushers")[0]?.id).toBe("ez-bar-skull-crusher");
  });
});
