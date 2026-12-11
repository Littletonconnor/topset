// pnpm check:repo, inside pnpm verify: every repository-wide check in one run.
import { fileURLToPath } from "node:url";
import { checkAgents } from "./src/agents.ts";
import { commandChecker } from "./src/commands.ts";
import { checkDisableComments } from "./src/disable-comments.ts";
import { PACKAGE_SWIFT, checkSwiftFiles, checkSwiftLayers, checkTypeScriptImports } from "./src/layers.ts";
import { checkPlacement } from "./src/placement.ts";
import { report } from "./src/problem.ts";
import { openRepo } from "./src/repo-files.ts";
import { parsePackageSwift } from "./src/swift-package.ts";

const root = fileURLToPath(new URL("..", import.meta.url));
const repo = openRepo(root);
const targets = repo.exists(PACKAGE_SWIFT) ? parsePackageSwift(repo.read(PACKAGE_SWIFT)) : [];

process.exitCode = report("check:repo", [
  ...checkPlacement(repo.files),
  ...checkSwiftLayers(targets),
  ...checkSwiftFiles(repo.files, targets),
  ...checkTypeScriptImports(repo.files, repo.read),
  ...checkDisableComments(repo.files, repo.read),
  ...checkAgents({ ...repo, knownCommand: commandChecker(root) }),
]);
