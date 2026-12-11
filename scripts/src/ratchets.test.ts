import { expect, test } from "vitest";
import { checkLintOverrides, checkTestCounts, countLintOverrides, parseRatchets, tightened } from "./ratchets.ts";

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

test("a package's test count may rise, never fall", () => {
  expect(checkTestCounts({ "@topset/a": 10 }, { "@topset/a": 12 })).toEqual([]);
  const problems = checkTestCounts({ "@topset/a": 10, "@topset/b": 5 }, { "@topset/a": 9 });
  expect(problems.map((problem) => problem.message.split(";")[0])).toEqual([
    "@topset/a has 9 tests",
    "@topset/b has 0 tests",
  ]);
});

test("tightening keeps the lowest override count and the highest test counts", () => {
  const recorded = { lintOverrides: 4, tests: { "@topset/a": 10, "@topset/b": 5 } };
  expect(tightened(recorded, 3, { "@topset/a": 12, "@topset/b": 5, "@topset/c": 1 })).toEqual({
    lintOverrides: 3,
    tests: { "@topset/a": 12, "@topset/b": 5, "@topset/c": 1 },
  });
  expect(tightened(recorded, 6, { "@topset/a": 8 }).lintOverrides).toBe(4);
});

test("parses the ratchets file and refuses any other shape", () => {
  expect(parseRatchets('{"lintOverrides": 2, "tests": {"@topset/a": 3}}')).toEqual({
    lintOverrides: 2,
    tests: { "@topset/a": 3 },
  });
  expect(() => parseRatchets('{"tests": {}}')).toThrow("scripts/ratchets.json must be");
});
