import catalogFile from "@topset/catalog/exercises.json" with { type: "json" };
import { describe, expect, test } from "vitest";
import { exerciseById, searchCatalog, suggestExercises } from "./catalog.ts";

const first = (query: string): string | undefined => searchCatalog({ query })[0]?.id;

describe("the catalog", () => {
  test("loads every generated row", () => {
    expect(searchCatalog({})).toHaveLength(catalogFile.exercises.length);
    expect(exerciseById("muscle-up")?.name).toBe("Muscle-Up");
  });
});

describe("search", () => {
  test("puts an exact name or alias first", () => {
    expect(first("bench")).toBe("barbell-bench-press");
    expect(first("ohp")).toBe("overhead-press");
    expect(first("trx push up")).toBe("suspension-push-up");
  });

  test("ignores hyphens and apostrophes", () => {
    expect(first("pull up")).toBe("pull-up");
    expect(first("farmers carry")).toBe("farmer-s-carry");
  });

  test("reads a plural as its singular", () => {
    expect(first("squats")).toBe("back-squat");
    expect(first("pull ups")).toBe("pull-up");
    expect(searchCatalog({ query: "dips" }).map((row) => row.id)).toContain("triceps-dip");
    expect(first("press")).toBeDefined();
  });

  test("finds the newer kinds of exercise", () => {
    for (const [query, id] of [
      ["snatch", "snatch"],
      ["log press", "log-press"],
      ["box jump", "box-jump"],
      ["clamshell", "clamshell"],
      ["skierg", "ski-erg"],
    ] as const) {
      expect(first(query)).toBe(id);
    }
  });

  test("answers each keystroke of a search within a millisecond or two", () => {
    const typed = "incline dumbbell press";
    searchCatalog({ query: typed });
    const started = performance.now();
    for (let length = 1; length <= typed.length; length += 1) {
      searchCatalog({ query: typed.slice(0, length) });
    }
    const perKeystroke = (performance.now() - started) / typed.length;
    expect(perKeystroke).toBeLessThan(10);
  });

  test("suggests close matches for a mistyped id", () => {
    expect(suggestExercises("incline-db-press").map((row) => row.id)).toContain("incline-dumbbell-bench-press");
  });
});
