// pnpm check:repo, inside pnpm verify: every repository-wide check in one run.
import { spawnSync } from "node:child_process";
import { readFileSync, writeFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import lintConfig from "../oxlint.config.ts";
import { checkAgents } from "./src/agents.ts";
import { commandChecker } from "./src/commands.ts";
import { checkDisableComments } from "./src/disable-comments.ts";
import { PACKAGE_SWIFT, checkSwiftFiles, checkSwiftLayers, checkTypeScriptImports } from "./src/layers.ts";
import { checkPlacement } from "./src/placement.ts";
import { BUDGETS_FILE, checkBudgetTests, checkBudgetsTighten, parseBudgets, parseRetired } from "./src/perf-budgets.ts";
import { checkPins } from "./src/pins.ts";
import { report } from "./src/problem.ts";
import { checkSharedFixtures } from "./src/shared-fixtures.ts";
import { checkTestRfcLinks } from "./src/test-links.ts";
import { RATCHETS_FILE, checkLintOverrides, countLintOverrides, parseRatchets, tightened } from "./src/ratchets.ts";
import { openRepo } from "./src/repo-files.ts";
import { parsePackageSwift } from "./src/swift-package.ts";

const root = fileURLToPath(new URL("..", import.meta.url));
const repo = openRepo(root);
const targets = repo.exists(PACKAGE_SWIFT) ? parsePackageSwift(repo.read(PACKAGE_SWIFT)) : [];

const ratchetsPath = `${root}${RATCHETS_FILE}`;
const ratchets = parseRatchets(readFileSync(ratchetsPath, "utf8"));
const overrides = countLintOverrides(lintConfig.overrides ?? []);
if (overrides < ratchets.lintOverrides) {
  writeFileSync(ratchetsPath, `${JSON.stringify(tightened(ratchets, overrides, {}), null, 2)}\n`);
}

const budgets = parseBudgets(repo.read(BUDGETS_FILE));
// main's budgets, when this checkout has them (CI fetches main first). Without them only the tests are checked.
const onMain = spawnSync("git", ["show", `origin/main:${BUDGETS_FILE}`], { cwd: root, encoding: "utf8" });
const mainBudgets = onMain.status === 0 ? parseBudgets(onMain.stdout) : [];

process.exitCode = report("check:repo", [
  ...checkLintOverrides(ratchets.lintOverrides, overrides),
  ...checkPlacement(repo.files),
  ...checkSwiftLayers(targets),
  ...checkSwiftFiles(repo.files, targets),
  ...checkTypeScriptImports(repo.files, repo.read),
  ...checkDisableComments(repo.files, repo.read),
  ...checkSharedFixtures(repo.files, repo.read),
  ...checkTestRfcLinks(repo.files, repo.read),
  ...checkPins(repo.files, repo.read),
  ...checkBudgetTests(budgets, repo.files, repo.read),
  ...checkBudgetsTighten(mainBudgets, budgets, parseRetired(repo.read(BUDGETS_FILE))),
  ...checkAgents({ ...repo, knownCommand: commandChecker(root) }),
]);
