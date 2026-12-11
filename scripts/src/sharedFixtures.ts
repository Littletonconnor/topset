// Every training fixture runs in both languages (RFC 0005, part 1). A fixture
// file is "run" by a suite when a test file in that suite names it, as
// fixture("e1rm") in TypeScript or "e1rm" in a Swift test. The Swift suite
// counts once it exists, so the port cannot land with a fixture left out.
import type { Problem } from "./problem.ts";

const FIXTURES = "packages/training/fixtures/";
const SUITES = [
  { name: "TypeScript", folder: "packages/training/test/", extension: ".ts", required: true },
  { name: "Swift", folder: "apps/ios/Packages/TopsetKit/Tests/TrainingTests/", extension: ".swift", required: false },
] as const;

function fixtureNames(files: readonly string[]): string[] {
  return files
    .filter((file) => file.startsWith(FIXTURES) && file.endsWith(".json") && !file.slice(FIXTURES.length).includes("/"))
    .map((file) => file.slice(FIXTURES.length, -".json".length));
}

export function checkSharedFixtures(files: readonly string[], read: (file: string) => string): Problem[] {
  const names = fixtureNames(files);
  return SUITES.flatMap((suite) => {
    const tests = files.filter((file) => file.startsWith(suite.folder) && file.endsWith(suite.extension));
    if (tests.length === 0 && !suite.required) {
      return [];
    }
    const text = tests.map((file) => read(file)).join("\n");
    return names
      .filter((name) => !text.includes(`"${name}"`))
      .map((name) => ({
        file: `${FIXTURES}${name}.json`,
        message: `No ${suite.name} test in ${suite.folder} runs this fixture. Load it by name ("${name}") in that suite. (RFC 0005)`,
      }));
  });
}
