// Prints the TopsetKit test targets a change can break, one per line, for
// scripts/xcode.sh to pass as -only-testing. Prints "all" when every test
// should run. The changed files come from git: `node scripts/swiftTests.ts
// <base> [<head>]`, by default the merge commit's first parent, which is what
// a pull request's checkout holds.
import { spawnSync } from "node:child_process";
import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { parsePackageSwift } from "./src/swiftPackage.ts";
import { PACKAGE_DIR, selectTests } from "./src/swiftTestSelection.ts";

const root = fileURLToPath(new URL("..", import.meta.url));
const [base = "HEAD^1", head = "HEAD"] = process.argv.slice(2);

const diff = spawnSync("git", ["diff", "--name-only", base, head], { cwd: root, encoding: "utf8" });
if (diff.status !== 0) {
  process.stderr.write(`swiftTests: git diff ${base} ${head} failed, so every test runs.\n${diff.stderr}`);
  process.stdout.write("all\n");
  process.exit(0);
}
const changed = diff.stdout.split("\n").filter((line) => line !== "");
const targets = parsePackageSwift(readFileSync(`${root}${PACKAGE_DIR}Package.swift`, "utf8"));
const selection = selectTests(targets, changed);
if (selection.kind === "all") {
  process.stderr.write(`swiftTests: ${selection.because} changed, so every test runs.\n`);
  process.stdout.write("all\n");
} else {
  process.stderr.write(`swiftTests: ${changed.length} files changed; ${selection.tests.length} test targets run.\n`);
  process.stdout.write(selection.tests.map((name) => `${name}\n`).join(""));
}
