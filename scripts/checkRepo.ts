// pnpm check:repo, inside pnpm verify: every repository-wide check in one run.
import { spawnSync } from "node:child_process";
import { readFileSync, writeFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import lintConfig from "../oxlint.config.ts";
import { checkAgents } from "./src/agents.ts";
import { checkChangedWords } from "./src/changedWords.ts";
import { commandChecker } from "./src/commands.ts";
import { SAME_FILE, checkComponentPictures, parseSame } from "./src/componentPictures.ts";
import { checkDeployWatch } from "./src/deployWatch.ts";
import { MAC_ONLY_TESTS, checkMacOnlyTests, parseMacOnlyTests } from "./src/linuxKit.ts";
import { checkDisableComments } from "./src/disableComments.ts";
import {
  PACKAGE_SWIFT,
  checkSwiftFileNames,
  checkSwiftFiles,
  checkSwiftLayers,
  checkTypeScriptImports,
} from "./src/layers.ts";
import { checkPlacement } from "./src/placement.ts";
import {
  BUDGETS_FILE,
  FIELD_BUDGETS_FILE,
  checkBudgetTests,
  checkBudgetsTighten,
  checkFieldBudgets,
  parseBudgets,
  parseRetired,
} from "./src/perfBudgets.ts";
import { checkNoOwnModel } from "./src/noOwnModel.ts";
import { checkPins } from "./src/pins.ts";
import { report } from "./src/problem.ts";
import { checkKeptKeys } from "./src/keptKeys.ts";
import { checkSharedFixtures } from "./src/sharedFixtures.ts";
import { checkTestRfcLinks } from "./src/testLinks.ts";
import { checkGalleryLight } from "./src/galleryLight.ts";
import { checkSectionFooters } from "./src/sectionFooters.ts";
import { checkUserCopy } from "./src/userCopy.ts";
import { HOOKS_PATH, checkHookSetup } from "./src/verifiedPush.ts";
import {
  RATCHETS_FILE,
  checkLintOverrides,
  checkSwiftLintOverrides,
  countLintOverrides,
  countSwiftLintOverrides,
  isRecord,
  parseRatchets,
  tightened,
} from "./src/ratchets.ts";
import { openRepo } from "./src/repoFiles.ts";
import { parsePackageSwift } from "./src/swiftPackage.ts";
import { checkSwiftAccess } from "./src/swiftAccess.ts";
import { checkSwiftCalls } from "./src/swiftCalls.ts";
import { checkSwiftDiagnostics } from "./src/swiftDiagnostics.ts";
import { checkSwiftImports } from "./src/swiftImports.ts";
import { checkSwiftSettings } from "./src/swiftSettings.ts";
import { readSources } from "./src/swiftSource.ts";
import { checkBareCounts, findBareCounts } from "./src/swiftCounts.ts";
import { checkDrawingWork, findDrawingWork } from "./src/swiftDrawing.ts";
import { checkSwiftExclusive } from "./src/swiftExclusive.ts";
import { checkSwiftLinks } from "./src/swiftLinks.ts";
import { checkSwiftChains } from "./src/swiftChains.ts";
import { checkSwiftHidden } from "./src/swiftHidden.ts";
import { checkStoredCodables } from "./src/swiftStored.ts";
import { checkSwiftStyles } from "./src/swiftStyles.ts";
import { checkSwiftSwitches } from "./src/swiftSwitches.ts";
import { checkSwiftUnknown } from "./src/swiftUnknown.ts";
import { APP_PROJECT, checkProjectIds } from "./src/swiftProject.ts";
import { SIGNED_BUNDLES, SIGNING_SCRIPT, checkSignedEntitlements } from "./src/swiftEntitlements.ts";
import { APP_SCHEME, checkSchemeTests } from "./src/swiftScheme.ts";
import { RETRY_WORKFLOW, checkMacRetry, isWorkflow } from "./src/macRetry.ts";
import { APP_PLIST, checkUrlScheme } from "./src/swiftUrlScheme.ts";
import { SWIFT_VERSION_FILE, XCODE_VERSION_FILE, checkSwiftPins } from "./src/swiftToolchain.ts";

const root = fileURLToPath(new URL("..", import.meta.url));
const repo = openRepo(root);
const targets = repo.exists(PACKAGE_SWIFT) ? parsePackageSwift(repo.read(PACKAGE_SWIFT)) : [];

const swiftSources = readSources(repo.files, repo.read);

const drawing = findDrawingWork(swiftSources);
const bareCounts = findBareCounts(repo.files, repo.read);

const ratchetsPath = `${root}${RATCHETS_FILE}`;
const ratchets = parseRatchets(readFileSync(ratchetsPath, "utf8"));
const overrides = {
  lintOverrides: countLintOverrides(lintConfig.overrides),
  swiftLintOverrides: countSwiftLintOverrides(
    repo.files.filter((file) => file.endsWith(".swiftlint.yml")).map((file) => repo.read(file)),
  ),
  drawingWork: drawing.length,
  bareCounts: bareCounts.length,
};
if (
  overrides.lintOverrides < ratchets.lintOverrides ||
  overrides.swiftLintOverrides < ratchets.swiftLintOverrides ||
  overrides.drawingWork < ratchets.drawingWork ||
  overrides.bareCounts < ratchets.bareCounts
) {
  writeFileSync(ratchetsPath, `${JSON.stringify(tightened(ratchets, overrides, {}), null, 2)}\n`);
}
const rootManifest: unknown = JSON.parse(repo.read("package.json"));
const prepareScript =
  isRecord(rootManifest) && isRecord(rootManifest.scripts) ? rootManifest.scripts.prepare : undefined;
const pinned = (file: string): string | null => (repo.exists(file) ? repo.read(file).trim() : null);

const budgets = parseBudgets(repo.read(BUDGETS_FILE));
// The budgets of the main commit this work started from, not of main's newest, whose own new budgets would read
// here as removed. Without a main to compare with, only the tests are checked.
const git = (...args: string[]) => spawnSync("git", args, { cwd: root, encoding: "utf8" });
const start = git("merge-base", "HEAD", "origin/main").stdout.trim();
const onMain = git("show", `${start || "origin/main"}:${BUDGETS_FILE}`);
const mainBudgets = onMain.status === 0 ? parseBudgets(onMain.stdout) : [];
const wordChange = {
  changed: start === "" ? [] : git("diff", "--name-only", "--no-renames", start).stdout.split("\n").filter(Boolean),
  before: (file: string) => git("show", `${start}:${file}`).stdout,
};

process.exitCode = report("check:repo", [
  ...checkLintOverrides(ratchets.lintOverrides, overrides.lintOverrides),
  ...checkSwiftLintOverrides(ratchets.swiftLintOverrides, overrides.swiftLintOverrides),
  ...checkSwiftPins(pinned(XCODE_VERSION_FILE), pinned(SWIFT_VERSION_FILE)),
  ...(repo.exists(PACKAGE_SWIFT) ? checkSwiftSettings(repo.read(PACKAGE_SWIFT)) : []),
  ...checkPlacement(repo.files),
  ...checkSwiftLayers(targets),
  ...(repo.exists(APP_SCHEME) ? checkSchemeTests(repo.read(APP_SCHEME), targets) : []),
  ...(repo.exists(APP_PROJECT) ? checkProjectIds(repo.read(APP_PROJECT)) : []),
  ...(repo.exists(RETRY_WORKFLOW)
    ? repo.files.filter(isWorkflow).flatMap((file) => checkMacRetry(file, repo.read(file), repo.read(RETRY_WORKFLOW)))
    : []),
  ...(repo.exists(APP_PLIST) ? checkUrlScheme(repo.read(APP_PLIST)) : []),
  ...(repo.exists(SIGNING_SCRIPT)
    ? SIGNED_BUNDLES.flatMap((bundle) =>
        checkSignedEntitlements(bundle, repo.read(bundle.file), repo.read(SIGNING_SCRIPT)),
      )
    : []),
  ...checkSwiftFiles(repo.files, targets),
  ...checkSwiftFileNames(repo.files),
  ...checkTypeScriptImports(repo.files, repo.read),
  ...checkDisableComments(repo.files, repo.read),
  ...checkKeptKeys(repo.files, repo.read),
  ...checkSharedFixtures(repo.files, repo.read),
  ...checkTestRfcLinks(repo.files, repo.read),
  ...checkPins(repo.files, repo.read),
  ...checkNoOwnModel(repo.files, repo.read),
  ...checkUserCopy(repo.files, repo.read),
  ...checkSectionFooters(repo.files, repo.read),
  ...checkGalleryLight(repo.files, repo.read),
  ...checkSwiftDiagnostics(repo.files, repo.read),
  ...checkSwiftImports(swiftSources),
  ...checkSwiftAccess(swiftSources),
  ...checkSwiftSwitches(swiftSources),
  ...checkSwiftCalls(swiftSources),
  ...checkSwiftStyles(swiftSources),
  ...checkSwiftHidden(swiftSources),
  ...checkSwiftChains(swiftSources),
  ...checkSwiftExclusive(swiftSources),
  ...checkSwiftLinks(swiftSources),
  ...checkSwiftUnknown(swiftSources),
  ...checkDrawingWork(ratchets.drawingWork, drawing, wordChange.changed),
  ...checkBareCounts(ratchets.bareCounts, bareCounts, wordChange.changed),
  ...checkStoredCodables(swiftSources),
  ...checkMacOnlyTests(parseMacOnlyTests(repo.read(MAC_ONLY_TESTS)), repo.files, repo.read),
  ...checkChangedWords(repo.files, repo.read, wordChange),
  ...checkComponentPictures(swiftSources, repo.read, {
    ...wordChange,
    same: parseSame(repo.exists(SAME_FILE) ? repo.read(SAME_FILE) : "{}"),
  }),
  ...checkDeployWatch(repo.files, repo.read),
  ...checkBudgetTests(budgets, repo.files, repo.read),
  ...checkFieldBudgets(budgets, repo.read(FIELD_BUDGETS_FILE)),
  ...checkBudgetsTighten(mainBudgets, budgets, parseRetired(repo.read(BUDGETS_FILE))),
  ...checkHookSetup(prepareScript, repo.exists(`${HOOKS_PATH}/pre-push`)),
  ...checkAgents({ ...repo, knownCommand: commandChecker(root) }),
]);
