// pnpm check:tests, the last step of pnpm verify: the number of tests in each
// package may rise but never fall (RFC 0005, part 6). Counts come from the
// .test-results.json each package's test run writes, so every fixture case
// counts as its own test.
import { existsSync, readFileSync, readdirSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import { report } from "./src/problem.ts";
import { RATCHETS_FILE, checkTestCounts, isRecord, parseRatchets, tightened } from "./src/ratchets.ts";

const root = fileURLToPath(new URL("..", import.meta.url));

/** Workspace packages whose test script runs Vitest, by package name. */
function vitestPackages(): { name: string; dir: string }[] {
  const dirs = ["apps", "packages"].flatMap((group) =>
    readdirSync(join(root, group)).map((name) => join(root, group, name)),
  );
  return [...dirs, join(root, "scripts")].flatMap((dir) => {
    const file = join(dir, "package.json");
    if (!existsSync(file)) {
      return [];
    }
    const manifest: unknown = JSON.parse(readFileSync(file, "utf8"));
    if (!isRecord(manifest) || !isRecord(manifest.scripts)) {
      return [];
    }
    const { name } = manifest;
    const test = manifest.scripts.test;
    const usesVitest = typeof test === "string" && test.includes("vitest");
    return usesVitest && typeof name === "string" ? [{ name, dir }] : [];
  });
}

function countTests(dir: string): number {
  const file = join(dir, ".test-results.json");
  if (!existsSync(file)) {
    throw new Error(`${file} is missing. Run pnpm verify, which runs the tests first.`);
  }
  const results: unknown = JSON.parse(readFileSync(file, "utf8"));
  const total = isRecord(results) ? results.numTotalTests : undefined;
  if (typeof total !== "number") {
    throw new TypeError(`${file} has no numTotalTests.`);
  }
  return total;
}

const ratchetsPath = join(root, RATCHETS_FILE);
const recorded = parseRatchets(readFileSync(ratchetsPath, "utf8"));
const counts = Object.fromEntries(vitestPackages().map(({ name, dir }) => [name, countTests(dir)]));
const problems = checkTestCounts(recorded.tests, counts);
if (problems.length === 0) {
  const next = tightened(recorded, recorded.lintOverrides, counts);
  writeFileSync(ratchetsPath, `${JSON.stringify(next, null, 2)}\n`);
}
process.exitCode = report("check:tests", problems);
