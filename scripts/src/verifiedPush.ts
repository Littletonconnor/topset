// A push carries only content that pnpm verify passed. verify records the git
// tree of the working tree it checked; the pre-push hook compares each pushed
// branch tip with that record.
import { spawnSync } from "node:child_process";
import { existsSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import type { Problem } from "./problem.ts";

/** Where in the clone's git directory the record lives; git never commits or pushes it. */
export const RECORD_PATH = "topset-verified-tree";
export const HOOKS_PATH = "scripts/hooks";
const ZERO = /^0+$/;

function git(cwd: string, args: readonly string[], env: NodeJS.ProcessEnv = process.env): string {
  const result = spawnSync("git", args, { cwd, encoding: "utf8", env });
  if (result.status !== 0) {
    throw new Error(`git ${args[0] ?? ""} failed: ${result.stderr.trim()}`);
  }
  return result.stdout.trim();
}

/** True when the folder is inside a git work tree. */
export function isGitCheckout(cwd: string): boolean {
  return spawnSync("git", ["rev-parse", "--is-inside-work-tree"], { cwd, encoding: "utf8" }).stdout.trim() === "true";
}

/**
 * The tree id of the working tree as it is on disk: tracked files plus untracked
 * files that are not ignored. Built in a scratch index, so the real index is untouched.
 */
export function workingTree(cwd: string): string {
  const dir = mkdtempSync(join(tmpdir(), "topset-tree-"));
  const index = join(dir, "index");
  try {
    const env = { ...process.env, GIT_INDEX_FILE: index };
    const head = spawnSync("git", ["rev-parse", "--verify", "--quiet", "HEAD"], { cwd, encoding: "utf8" });
    if (head.status === 0) {
      git(cwd, ["read-tree", "HEAD"], env);
    }
    git(cwd, ["add", "--all", "."], env);
    return git(cwd, ["write-tree"], env);
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
}

/** Files that differ between two trees, for the message when verify changed files. */
export function changedFiles(cwd: string, before: string, after: string): string[] {
  return git(cwd, ["diff", "--name-only", before, after]).split("\n").filter(Boolean);
}

function recordFile(cwd: string): string {
  // Relative in the main checkout, absolute in a linked worktree.
  return resolve(cwd, git(cwd, ["rev-parse", "--git-path", RECORD_PATH]));
}

export function writeRecord(cwd: string, tree: string): void {
  writeFileSync(recordFile(cwd), `${tree}\n`);
}

export function readRecord(cwd: string): string | null {
  const file = recordFile(cwd);
  return existsSync(file) ? readFileSync(file, "utf8").trim() || null : null;
}

export interface PushedRef {
  readonly localRef: string;
  readonly localSha: string;
}

/** Parses the lines git gives the pre-push hook: `<local ref> <local sha> <remote ref> <remote sha>`. */
export function parsePushLines(input: string): PushedRef[] {
  return input
    .split("\n")
    .map((line) => line.trim().split(/\s+/))
    .filter((parts) => parts.length === 4)
    .map(([localRef = "", localSha = ""]) => ({ localRef, localSha }));
}

/**
 * Every pushed branch tip whose tree differs from the one verify passed. Deleting
 * a branch and pushing a tag add no content for CI to verify, so both pass.
 */
export function checkPush(
  refs: readonly PushedRef[],
  recorded: string | null,
  treeOf: (sha: string) => string,
): Problem[] {
  return refs.flatMap(({ localRef, localSha }) => {
    if (ZERO.test(localSha) || localRef.startsWith("refs/tags/")) {
      return [];
    }
    if (recorded !== null && treeOf(localSha) === recorded) {
      return [];
    }
    const branch = localRef.replace(/^refs\/heads\//, "");
    const reason =
      recorded === null ? "pnpm verify has not passed in this clone" : "pnpm verify did not pass on this content";
    return [{ file: branch, message: `${reason}. Run pnpm verify, then push again.` }];
  });
}

/** The tree of a commit, as the hook compares it with the record. */
export function treeOfCommit(cwd: string, sha: string): string {
  return git(cwd, ["rev-parse", `${sha}^{tree}`]);
}

/** Points git at the tracked hooks folder. */
export function installHooks(cwd: string): void {
  git(cwd, ["config", "core.hooksPath", HOOKS_PATH]);
}

/** The prepare script that turns the hook on, and the hook itself, must both exist. */
export function checkHookSetup(prepare: unknown, hookExists: boolean): Problem[] {
  const problems: Problem[] = [];
  if (prepare !== "node scripts/installHooks.ts") {
    problems.push({
      file: "package.json",
      message: 'scripts.prepare must be "node scripts/installHooks.ts", so pnpm install turns on the pre-push hook.',
    });
  }
  if (!hookExists) {
    problems.push({
      file: `${HOOKS_PATH}/pre-push`,
      message: "The pre-push hook is missing; it refuses pushes pnpm verify did not pass.",
    });
  }
  return problems;
}
