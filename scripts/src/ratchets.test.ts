import { expect, test } from "vitest";
import {
  checkLintOverrides,
  checkSwiftLintOverrides,
  checkTestCounts,
  countLintOverrides,
  countSwiftLintOverrides,
  parseRatchets,
  tightened,
} from "./ratchets.ts";

test("counts every rule an override switches off, in either spelling", () => {
  const overrides = [
    { files: ["a/**"], rules: { "no-console": "off", eqeqeq: "error" } },
    { files: ["b/**"], rules: { "max-lines": ["off"], complexity: 0 } },
    { files: ["c/**"], rules: { "no-restricted-imports": ["error", {}] } },
    { files: ["d/**"] },
  ];
  expect(countLintOverrides(overrides)).toBe(3);
});

test("lint overrides may stay level or fall, never rise", () => {
  expect(checkLintOverrides(3, 3)).toEqual([]);
  expect(checkLintOverrides(3, 2)).toEqual([]);
  expect(checkLintOverrides(3, 4).map((problem) => problem.file)).toEqual(["oxlint.config.ts"]);
});

test("counts each path a SwiftLint config excuses, and each rule a nested config disables", () => {
  const root = [
    "only_rules:",
    "  - force_try",
    "excluded:",
    "  - apps/ios/build",
    "custom_rules:",
    "  one_logger:",
    "    regex: print",
    "    excluded:",
    '      - "Sources/A/"',
    '      - "Sources/B/"',
    "  pounds_only:",
    "    regex: kg",
    "    included:",
    '      - "Sources/"',
  ].join("\n");
  const nested = ["disabled_rules:", "  - file_length", "  - force_unwrapping"].join("\n");
  expect(countSwiftLintOverrides([root])).toBe(2);
  expect(countSwiftLintOverrides([root, nested])).toBe(4);
});

test("SwiftLint overrides may stay level or fall, never rise", () => {
  expect(checkSwiftLintOverrides(3, 3)).toEqual([]);
  expect(checkSwiftLintOverrides(3, 4).map((problem) => problem.file)).toEqual([".swiftlint.yml"]);
});

test("a package's test count may rise, never fall", () => {
  expect(checkTestCounts({ "@topset/a": 10 }, { "@topset/a": 12 })).toEqual([]);
  const problems = checkTestCounts({ "@topset/a": 10, "@topset/b": 5 }, { "@topset/a": 9 });
  expect(problems.map((problem) => problem.message.split(";")[0])).toEqual([
    "@topset/a has 9 tests",
    "@topset/b has 0 tests",
  ]);
});

test("tightening keeps the lowest override count and the highest test counts", () => {
  const recorded = {
    lintOverrides: 4,
    swiftLintOverrides: 2,
    drawingWork: 5,
    bareCounts: 7,
    tests: { "@topset/a": 10, "@topset/b": 5 },
  };
  const lower = { lintOverrides: 3, swiftLintOverrides: 1, drawingWork: 5, bareCounts: 7 };
  expect(tightened(recorded, lower, { "@topset/a": 12, "@topset/b": 5, "@topset/c": 1 })).toEqual({
    lintOverrides: 3,
    swiftLintOverrides: 1,
    drawingWork: 5,
    bareCounts: 7,
    tests: { "@topset/a": 12, "@topset/b": 5, "@topset/c": 1 },
  });
  const higher = tightened(
    recorded,
    { lintOverrides: 6, swiftLintOverrides: 5, drawingWork: 5, bareCounts: 7 },
    { "@topset/a": 8 },
  );
  expect([higher.lintOverrides, higher.swiftLintOverrides]).toEqual([4, 2]);
});

test("parses the ratchets file and refuses any other shape", () => {
  expect(
    parseRatchets(
      '{"lintOverrides": 2, "swiftLintOverrides": 1, "drawingWork": 5, "bareCounts": 7, "tests": {"@topset/a": 3}}',
    ),
  ).toEqual({
    lintOverrides: 2,
    swiftLintOverrides: 1,
    drawingWork: 5,
    bareCounts: 7,
    tests: { "@topset/a": 3 },
  });
  expect(() => parseRatchets('{"tests": {}}')).toThrow("scripts/ratchets.json must be");
  expect(() => parseRatchets('{"lintOverrides": 2, "tests": {}}')).toThrow("scripts/ratchets.json must be");
});
