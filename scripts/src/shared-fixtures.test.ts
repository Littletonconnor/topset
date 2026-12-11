import { expect, test } from "vitest";
import { checkSharedFixtures } from "./shared-fixtures.ts";

const TS_TEST = "packages/training/test/fixtures.test.ts";
const SWIFT_TEST = "apps/ios/Packages/TopsetKit/Tests/TrainingTests/E1RMTests.swift";
const files = ["packages/training/fixtures/e1rm.json", "packages/training/fixtures/volume.json", TS_TEST];

test("passes when the TypeScript suite names every fixture and no Swift suite exists yet", () => {
  expect(checkSharedFixtures(files, () => 'fixture("e1rm"); fixture("volume");')).toEqual([]);
});

test("names each fixture a suite does not run", () => {
  const sources: Record<string, string> = { [TS_TEST]: 'fixture("e1rm")', [SWIFT_TEST]: 'load("e1rm")' };
  const problems = checkSharedFixtures([...files, SWIFT_TEST], (file) => sources[file] ?? "");
  expect(problems.map((problem) => [problem.file, problem.message.split(" in ")[0]])).toEqual([
    ["packages/training/fixtures/volume.json", "No TypeScript test"],
    ["packages/training/fixtures/volume.json", "No Swift test"],
  ]);
});
